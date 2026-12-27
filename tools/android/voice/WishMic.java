package org.littlelearninglab.voice;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.net.Uri;
import android.os.SystemClock;
import android.provider.Settings;
import android.util.Log;
import com.k2fsa.sherpa.onnx.FeatureConfig;
import com.k2fsa.sherpa.onnx.OnlineModelConfig;
import com.k2fsa.sherpa.onnx.OnlineRecognizer;
import com.k2fsa.sherpa.onnx.OnlineRecognizerConfig;
import com.k2fsa.sherpa.onnx.OnlineStream;
import com.k2fsa.sherpa.onnx.OnlineTransducerModelConfig;
import java.util.Arrays;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * 单次前台跟读。Godot 端不传答案，识别线程只返回音节的编号或状态码。
 * 不写文件、不请求网络、不记录音频和识别文本。每轮有独立对象，过期结果无法回到新关卡。
 */
public final class WishMic {
    private static final int STARTING = 1, LISTENING = 2, CHECKING = 3;
    private static final int QUIET = 4, RETRY = 5, UNAVAILABLE = 6, DENIED = 7, RESULT = 10;
    private static final ExecutorService worker = Executors.newSingleThreadExecutor();
    private static volatile Turn current;
    private static OnlineRecognizer model;
    private static OnlineRecognizer neutralModel;
    private WishMic() {}

    private static final class Turn {
        volatile boolean cancelled;
        volatile int status = STARTING;
        volatile int volume;
    }

    public static boolean granted(Activity activity) {
        return activity != null && activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO)
                == PackageManager.PERMISSION_GRANTED;
    }

    /** 只加载随包模型，预热不创建 AudioRecord，不申请权限。*/
    public static void warm(Activity activity) {
        Context context = activity.getApplicationContext();
        worker.execute(() -> {
            try {
                if (model == null) model = createModel(context, false);
            } catch (RuntimeException | LinkageError | OutOfMemoryError failed) {
                Log.w("WishVoice", "warm-up unavailable " + failed.getClass().getSimpleName());
            }
        });
    }

    public static void settings(Activity activity) {
        activity.runOnUiThread(() -> {
            try {
                Intent intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:" + activity.getPackageName()));
                activity.startActivity(intent);
            } catch (RuntimeException ex) {
                Log.w("WishVoice", "settings unavailable");
            }
        });
    }

    public static void begin(Activity activity) {
        cancel();
        Turn turn = new Turn();
        current = turn;
        if (!granted(activity)) {
            turn.status = DENIED;
            return;
        }
        if (!activity.hasWindowFocus()) {
            turn.status = RETRY;
            return;
        }
        Context context = activity.getApplicationContext();
        worker.execute(() -> capture(context, turn));
    }

    public static int poll() {
        Turn turn = current;
        if (turn == null) return 0;
        int status = turn.status;
        // 低十六位要能装下全部音节，只有收音期间才在高位附带音量。
        return status == LISTENING ? status | (turn.volume << 16) : status;
    }

    public static void cancel() {
        Turn turn = current;
        current = null;
        if (turn != null) turn.cancelled = true;
    }

    public static void close() {
        cancel();
        worker.execute(() -> {
            if (model != null) model.release();
            if (neutralModel != null) neutralModel.release();
            model = null;
            neutralModel = null;
        });
    }

    private static OnlineRecognizer createModel(Context context, boolean neutral) {
        OnlineTransducerModelConfig net = new OnlineTransducerModelConfig();
        net.setEncoder("wish_voice/encoder.onnx");
        net.setDecoder("wish_voice/decoder.onnx");
        net.setJoiner("wish_voice/joiner.onnx");
        OnlineModelConfig weights = new OnlineModelConfig();
        weights.setTransducer(net);
        weights.setTokens("wish_voice/tokens.txt");
        weights.setNumThreads(1);
        weights.setProvider("cpu");
        weights.setDebug(false);
        FeatureConfig feat = new FeatureConfig();
        feat.setSampleRate(SpeechWindow.RATE);
        feat.setFeatureDim(80);
        OnlineRecognizerConfig cfg = new OnlineRecognizerConfig();
        cfg.setFeatConfig(feat);
        cfg.setModelConfig(weights);
        cfg.setEnableEndpoint(false);
        cfg.setDecodingMethod(neutral ? "modified_beam_search" : "greedy_search");
        if (neutral) {
            cfg.setMaxActivePaths(8);
            cfg.setHotwordsFile("wish_voice/neutral.txt");
            // 与离线复核使用同一权重。仅在通用模型给出 ma 时复听，仍需两票确认 me。
            cfg.setHotwordsScore(5.25f);
            weights.setModelingUnit("cjkchar");
        }
        return new OnlineRecognizer(context.getAssets(), cfg);
    }

    private static int recognize(OnlineRecognizer model, float[] sound) {
        OnlineStream stream = model.createStream("");
        try {
            stream.acceptWaveform(sound, SpeechWindow.RATE);
            stream.inputFinished();
            while (model.isReady(stream)) model.decode(stream);
            return Syllable.indexOf(model.getResult(stream).getTokens());
        } finally {
            stream.release();
            Arrays.fill(sound, 0f);
        }
    }

    private static AudioRecord open() {
        int channel = AudioFormat.CHANNEL_IN_MONO;
        int encoding = AudioFormat.ENCODING_PCM_16BIT;
        int bytes = Math.max(SpeechWindow.FRAME * 16,
                AudioRecord.getMinBufferSize(SpeechWindow.RATE, channel, encoding) * 2);
        for (int source : new int[]{MediaRecorder.AudioSource.VOICE_RECOGNITION, MediaRecorder.AudioSource.MIC}) {
            AudioRecord input = null;
            try {
                input = new AudioRecord(source, SpeechWindow.RATE, channel, encoding, bytes);
                if (input.getState() == AudioRecord.STATE_INITIALIZED) {
                    input.startRecording();
                    if (input.getRecordingState() == AudioRecord.RECORDSTATE_RECORDING) return input;
                }
            } catch (SecurityException ex) {
                if (input != null) input.release();
                throw ex;
            } catch (IllegalArgumentException | IllegalStateException ignored) {
                // 部分机型仅支持普通麦克风输入源。
            }
            if (input != null) input.release();
        }
        return null;
    }

    private static void capture(Context context, Turn turn) {
        SpeechWindow window = new SpeechWindow();
        short[] block = new short[SpeechWindow.FRAME];
        try {
            if (turn.cancelled) return;
            if (model == null) model = createModel(context, false);
            if (turn.cancelled) return;
            AudioRecord input = open();
            if (input == null) {
                turn.status = UNAVAILABLE;
                return;
            }
            try {
                turn.status = LISTENING;
                int filled = 0;
                long deadline = SystemClock.elapsedRealtime() + 5700;
                while (!turn.cancelled && SystemClock.elapsedRealtime() < deadline) {
                    int n = input.read(block, filled, block.length - filled, AudioRecord.READ_NON_BLOCKING);
                    if (n < 0) {
                        turn.status = UNAVAILABLE;
                        return;
                    }
                    if (n == 0) {
                        SystemClock.sleep(7);
                        continue;
                    }
                    filled += n;
                    if (filled == block.length) {
                        if (window.append(block)) break;
                        turn.volume = window.meter;
                        filled = 0;
                    }
                }
            } finally {
                try { input.stop(); } finally { input.release(); }
            }
            if (turn.cancelled) return;
            turn.volume = 0;
            if (!window.hasVoice()) {
                turn.status = QUIET;
                return;
            }
            turn.status = CHECKING;
            int index = Syllable.read(window, new Syllable.Decoder() {
                @Override public int listen(float[] samples, boolean neutral) {
                    if (turn.cancelled) {
                        Arrays.fill(samples, 0f);
                        return Syllable.PHRASE;
                    }
                    // 两种解码策略在识别器创建时确定。只在 ma/me 复听期间换模型，
                    // 普通识别的流已经释放，串行工作线程不会与下一轮预热抢同一个实例。
                    if (neutral && neutralModel == null) {
                        model.release();
                        model = null;
                        neutralModel = createModel(context, true);
                    }
                    return recognize(neutral ? neutralModel : model, samples);
                }
            });
            if (turn.cancelled) return;
            turn.status = index < 0 ? RETRY : RESULT + index;
        } catch (SecurityException ex) {
            turn.status = DENIED;
        } catch (RuntimeException | LinkageError | OutOfMemoryError ex) {
            Log.w("WishVoice", "voice unavailable " + ex.getClass().getSimpleName());
            turn.status = UNAVAILABLE;
        } finally {
            Arrays.fill(block, (short)0);
            window.clear();
            if (neutralModel != null) {
                neutralModel.release();
                neutralModel = null;
            }
        }
    }
}
