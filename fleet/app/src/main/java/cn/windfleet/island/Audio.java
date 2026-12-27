package cn.windfleet.island;

import android.content.Context;
import android.content.res.AssetFileDescriptor;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.media.SoundPool;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;
import java.io.IOException;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Random;

/** 主线程管理对白、短音效和驾驶底声。所有音源都从应用包内读取。 */
final class Audio {
    private static final String TAG = "WindfleetAudio";
    private static final AudioAttributes SPEECH = new AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build();
    private static final float[] AMBIENCE = {.27f, .19f, .25f, .22f};
    private final Context context;
    private final Profile profile;
    private final Handler clock = new Handler(Looper.getMainLooper());
    private final SoundPool pool;
    private final HashMap<String, Integer> samples = new HashMap<>();
    private final HashSet<Integer> ready = new HashSet<>();
    private final SoundPlan plan = new SoundPlan(new Random());
    private boolean muted, closed, started;
    private MediaPlayer player, fading;
    private long fadeStart, requested, lastTouch;
    private String pending, current;
    private int terrain = -1, loop, motion;
    private float loopGain, boost;

    Audio(Context c, Profile p) {
        context = c;
        profile = p;
        pool = new SoundPool.Builder()
                       .setMaxStreams(8)
                       .setAudioAttributes(new AudioAttributes.Builder()
                                       .setUsage(AudioAttributes.USAGE_GAME)
                                       .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                       .build())
                       .build();
        pool.setOnLoadCompleteListener((soundPool, id, status) -> {
            if (closed)
                return;
            if (status == 0) {
                ready.add(id);
                if (terrain >= 0 && loop == 0)
                    startLoop();
            } else {
                Log.e(TAG, "无法解码音效 " + id + " 错误 " + status);
            }
        });
        for (String group : SoundPlan.MATERIALS)
            for (int i = 0; i < SoundPlan.count(group); i++) load(group + i);
        for (String name : SoundPlan.LOOPS) load(name);
    }

    private void load(String name) {
        try (AssetFileDescriptor fd = context.getAssets().openFd("sfx/" + name + ".ogg")) {
            samples.put(name, pool.load(fd, 1));
        } catch (IOException ex) {
            Log.e(TAG, name, ex);
        }
    }

    void fx(String group) {
        playEffect(group);
    }

    private int playEffect(String group) {
        if (muted || closed || !profile.effects)
            return 0;
        // 拖过连续方格会在极短时间触发多个按键，保留最先一次触感。
        long now = SystemClock.uptimeMillis();
        if (group.equals("press")) {
            if (now - lastTouch < 68)
                return 0;
            lastTouch = now;
        }
        Integer id = samples.get(plan.material(group));
        if (id == null || !ready.contains(id))
            return 0;
        float gain = SoundPlan.gain(group);
        if (speaking() && !group.equals("win"))
            gain *= .71f;
        return pool.play(id, gain, gain, 1, 0, 1);
    }

    void cancelMotion() {
        if (motion != 0) {
            pool.stop(motion);
            motion = 0;
        }
    }

    void demonstrate(int vehicle) {
        cancelMotion();
        motion = playEffect(SoundPlan.motion(vehicle));
        saySoon("about" + vehicle, 185);
    }

    void effectsChanged() {
        if (profile.effects) {
            fx("win");
            startLoop();
        } else {
            silenceEffects();
        }
    }

    void drive(int next) {
        if (terrain == next && next >= 0 && loop != 0)
            return;
        if (next >= 0 && terrain != next)
            stopLoop();
        terrain = next;
        boost = 0;
        if (next < 0)
            adjustLoop();
        else
            startLoop();
    }

    private void startLoop() {
        if (closed || muted || !profile.effects || terrain < 0 || loop != 0)
            return;
        Integer id = samples.get(SoundPlan.LOOPS[terrain]);
        if (id == null || !ready.contains(id))
            return;
        loop = pool.play(id, 0, 0, 5, -1, 1);
        if (loop == 0)
            Log.w(TAG, "驾驶底声启动失败 " + terrain);
        adjustLoop();
    }

    void accelerate(float value) {
        if (loop != 0 && Math.abs(boost - value) > .018f) {
            boost = value;
            pool.setRate(loop, 1 + value * (terrain == Fleet.SEA ? .065f : .145f));
        }
    }

    // 只在响度变化时调度。转场淡出，讲解开始时压低环境声，结束后平缓恢复。
    private final Runnable mix = new Runnable() {
        @Override
        public void run() {
            if (closed || loop == 0)
                return;
            float target = terrain < 0 ? 0 : AMBIENCE[terrain] * (speaking() ? .34f : 1f);
            loopGain += (target - loopGain) * (loopGain > target ? .39f : .19f);
            boolean settled = Math.abs(target - loopGain) < .004f;
            if (settled)
                loopGain = target;
            pool.setVolume(loop, loopGain, loopGain);
            if (!settled)
                clock.postDelayed(this, 22);
            else if (target == 0)
                stopLoop();
        }
    };

    private void adjustLoop() {
        clock.removeCallbacks(mix);
        if (loop != 0)
            mix.run();
    }

    private void stopLoop() {
        clock.removeCallbacks(mix);
        if (loop != 0)
            pool.stop(loop);
        loop = 0;
        loopGain = 0;
    }

    private void silenceEffects() {
        stopLoop();
        cancelMotion();
        // 重新回到前台时不要复播之前已经过时的触碰声。
        pool.autoPause();
    }

    void vary(String group) {
        saySoon(plan.line(group), group.equals("win") || group.equals("done") ? 340 : 65);
    }

    void praise(int mode) {
        saySoon(plan.praise(mode), 93);
    }

    void say(String key) {
        saySoon(key, 0);
    }

    void saySoon(String key, long delay) {
        if (closed || muted || !profile.speech || key == null)
            return;
        long now = SystemClock.uptimeMillis();
        if ((key.equals(pending) || key.equals(current)) && now - requested < 340)
            return;
        stop();
        requested = now;
        pending = key;
        clock.postDelayed(prepare, Math.max(delay, fading == null ? 0 : 72));
        adjustLoop();
    }

    private final Runnable prepare = this::preparePending;

    private void preparePending() {
        String key = pending;
        pending = null;
        if (key == null || closed || muted || !profile.speech)
            return;
        open(key);
    }

    private void open(String key) {
        try (AssetFileDescriptor file = context.getAssets().openFd("voice/" + key + ".ogg")) {
            MediaPlayer mp = player = new MediaPlayer();
            current = key;
            mp.setAudioAttributes(SPEECH);
            mp.setDataSource(file.getFileDescriptor(), file.getStartOffset(), file.getLength());
            mp.setOnPreparedListener(m -> {
                if (m == player && !closed && !muted && profile.speech) {
                    try {
                        m.start();
                        started = true;
                    } catch (IllegalStateException e) {
                        Log.e(TAG, "启动讲解失败 " + key, e);
                        finish(m);
                    }
                }
            });
            mp.setOnCompletionListener(this::finish);
            mp.setOnErrorListener((m, what, extra) -> {
                Log.w(TAG, "播放失败 " + key + " " + what + " " + extra);
                finish(m);
                return true;
            });
            mp.prepareAsync();
        } catch (IOException | IllegalArgumentException | IllegalStateException ex) {
            releaseSpeech();
            adjustLoop();
            Log.e(TAG, "无法播放 " + key, ex);
        }
    }

    private void finish(MediaPlayer completed) {
        if (completed == player) {
            releaseSpeech();
            adjustLoop();
        } else if (completed == fading)
            releaseFade();
    }

    boolean speaking() {
        return pending != null || player != null;
    }

    private final Runnable fade = new Runnable() {
        @Override
        public void run() {
            if (fading == null)
                return;
            float remaining = 1 - (SystemClock.uptimeMillis() - fadeStart) / 58f;
            if (remaining <= 0) {
                releaseFade();
                return;
            }
            float volume = remaining * remaining;
            try {
                fading.setVolume(volume, volume);
                clock.postDelayed(this, 12);
            } catch (IllegalStateException e) {
                releaseFade();
            }
        }
    };

    private void releaseFade() {
        clock.removeCallbacks(fade);
        if (fading != null) {
            fading.release();
            fading = null;
        }
    }

    private void releaseSpeech() {
        if (player != null)
            player.release();
        player = null;
        started = false;
        current = null;
    }

    void stop() {
        clock.removeCallbacks(prepare);
        pending = null;
        if (player != null && started && !closed && !muted && profile.speech) {
            releaseFade();
            fading = player;
            player = null;
            fadeStart = SystemClock.uptimeMillis();
            fade.run();
        }
        releaseSpeech();
        if (muted || closed || !profile.speech)
            releaseFade();
        adjustLoop();
    }

    void mute(boolean value) {
        if (closed)
            return;
        muted = value;
        if (value) {
            stop();
            silenceEffects();
        }
    }

    void release() {
        if (closed)
            return;
        mute(true);
        closed = true;
        clock.removeCallbacksAndMessages(null);
        pool.setOnLoadCompleteListener(null);
        pool.release();
    }
}
