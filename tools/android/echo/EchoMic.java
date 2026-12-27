package org.littlelearninglab.echo;

import android.Manifest;
import android.app.Activity;
import android.app.Application;
import android.content.Context;
import android.content.pm.PackageManager;
import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioRecord;
import android.media.AudioTrack;
import android.media.MediaRecorder;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.view.ViewTreeObserver;

/** 仅英语包包含的静态桥。跨过 Godot 边界的只有状态枚举和剩余时长。 */
public final class EchoMic {
    private static final Handler UI=new Handler(Looper.getMainLooper());
    private static volatile Ticket current;
    private static volatile int idle=EchoTurn.READY;
    private EchoMic() {}

    public static boolean available(Activity a) {
        try {
            if (a==null || a.isFinishing() || a.isDestroyed()) return false;
            if (Build.HARDWARE.equals("ranchu") || Build.HARDWARE.equals("goldfish")
                    || Build.PRODUCT.startsWith("sdk_") || Build.MODEL.contains("Android SDK")) return false;
            return a.getPackageManager().hasSystemFeature(PackageManager.FEATURE_MICROPHONE);
        } catch (RuntimeException failed) {
            return false;
        }
    }

    public static boolean granted(Activity a) {
        try {
            return a!=null && a.checkSelfPermission(Manifest.permission.RECORD_AUDIO)
                    ==PackageManager.PERMISSION_GRANTED;
        } catch (RuntimeException failed) {
            return false;
        }
    }

    public static void begin(Activity a) {
        cancel();
        if (!available(a)) { idle=EchoTurn.UNAVAILABLE; return; }
        if (!granted(a)) { idle=EchoTurn.DENIED; return; }
        try {
            Ticket ticket=new Ticket(a);
            current=ticket;
            if (!UI.post(ticket::start)) complete(ticket,EchoTurn.UNAVAILABLE);
        } catch (RuntimeException | LinkageError | OutOfMemoryError failed) {
            cancel();
            idle=EchoTurn.UNAVAILABLE;
        }
    }

    public static int poll() {
        Ticket ticket=current;
        return ticket==null ? idle : ticket.turn.state();
    }

    public static int remainingMs() {
        Ticket ticket=current;
        return ticket==null ? 0 : ticket.turn.remaining();
    }

    public static void finish() {
        Ticket ticket=current;
        if (ticket!=null) ticket.turn.finish();
    }

    public static void cancel() {
        Ticket ticket;
        synchronized (EchoMic.class) {
            ticket=current;
            idle=EchoTurn.READY;
            current=null;
        }
        if (ticket!=null) ticket.discard();
    }

    private static synchronized void complete(Ticket ticket,int state) {
        if (ticket!=current) return;
        idle=state;
        current=null;
        ticket.discard();
    }

    private static final class Ticket implements Application.ActivityLifecycleCallbacks,
            ViewTreeObserver.OnWindowFocusChangeListener {
        final Activity owner;
        final EchoTurn turn;
        final long clicked=SystemClock.elapsedRealtime();
        ViewTreeObserver window;

        Ticket(Activity activity) {
            owner=activity;
            turn=new EchoTurn(new Phone(this));
        }

        void start() {
            // UI 线程卡顿时让本轮点击失效，避免儿童离开后才迟到启动。
            if (this!=current) return;
            try {
                if (SystemClock.elapsedRealtime()-clicked>600 || !owner.hasWindowFocus()) {
                    complete(this,EchoTurn.UNAVAILABLE);
                    return;
                }
                window=owner.getWindow().getDecorView().getViewTreeObserver();
                window.addOnWindowFocusChangeListener(this);
                owner.getApplication().registerActivityLifecycleCallbacks(this);
                new Thread(()->{
                    // 上一个原声尾音消退后才给本次按键打开设备。
                    SystemClock.sleep(150);
                    if (this!=current) return;
                    if (SystemClock.elapsedRealtime()-clicked>900) {
                        complete(this,EchoTurn.UNAVAILABLE);
                        return;
                    }
                    turn.run();
                    complete(this,turn.state());
                },"LocalEcho").start();
            } catch (RuntimeException | LinkageError | OutOfMemoryError failed) {
                complete(this,EchoTurn.UNAVAILABLE);
            }
        }

        void discard() {
            turn.cancel();
            UI.post(()->{
                if (window!=null && window.isAlive()) window.removeOnWindowFocusChangeListener(this);
                owner.getApplication().unregisterActivityLifecycleCallbacks(this);
            });
        }

        // 即使 Godot 已暂停更新，也要立即结束这一轮。
        @Override public void onWindowFocusChanged(boolean focus) {
            if (!focus) complete(this,EchoTurn.READY);
        }
        @Override public void onActivityPaused(Activity a) {
            if (a==owner) complete(this,EchoTurn.READY);
        }
        @Override public void onActivityStopped(Activity a) { onActivityPaused(a); }
        @Override public void onActivityDestroyed(Activity a) { onActivityPaused(a); }
        @Override public void onActivityCreated(Activity a,Bundle b) {}
        @Override public void onActivityStarted(Activity a) {}
        @Override public void onActivityResumed(Activity a) {}
        @Override public void onActivitySaveInstanceState(Activity a,Bundle b) {}
    }

    private static final class Phone implements EchoTurn.Audio {
        final Ticket ticket;
        final AudioManager audio;
        AudioRecord mic;
        AudioTrack track;

        Phone(Ticket t) {
            ticket=t;
            audio=(AudioManager)t.owner.getSystemService(Context.AUDIO_SERVICE);
        }

        @Override public long now() { return SystemClock.elapsedRealtime(); }
        @Override public void waitFrame() { SystemClock.sleep(10); }

        @Override public int check() {
            Activity a=ticket.owner;
            if (ticket!=current || !a.hasWindowFocus() || a.isFinishing() || a.isDestroyed())
                return EchoTurn.UNAVAILABLE;
            if (!granted(a)) return EchoTurn.DENIED;
            if (audio==null || audio.getMode()!=AudioManager.MODE_NORMAL || audio.isMicrophoneMute()
                    || audio.isStreamMute(AudioManager.STREAM_MUSIC)
                    || audio.getStreamVolume(AudioManager.STREAM_MUSIC)==0) return EchoTurn.UNAVAILABLE;
            return EchoTurn.READY;
        }

        @Override public void openInput() {
            final int channel=AudioFormat.CHANNEL_IN_MONO;
            final int encoding=AudioFormat.ENCODING_PCM_16BIT;
            int size=AudioRecord.getMinBufferSize(EchoTurn.RATE,channel,encoding);
            if (size<=0) throw new IllegalStateException();
            mic=new AudioRecord(MediaRecorder.AudioSource.MIC,EchoTurn.RATE,channel,encoding,
                    Math.max(EchoTurn.RATE/5,size*2));
            if (mic.getState()!=AudioRecord.STATE_INITIALIZED || check()!=EchoTurn.READY)
                throw new IllegalStateException();
            mic.startRecording();
            if (mic.getRecordingState()!=AudioRecord.RECORDSTATE_RECORDING) throw new IllegalStateException();
        }
        @Override public int read(short[] data,int start,int count) {
            return mic.read(data,start,count,AudioRecord.READ_NON_BLOCKING);
        }
        @Override public void closeInput() {
            AudioRecord old=mic;
            mic=null;
            if (old==null) return;
            try { old.stop(); } catch (RuntimeException ignored) {}
            try { old.release(); } catch (RuntimeException ignored) {}
        }

        @Override public void openOutput(short[] data,int count) {
            AudioAttributes.Builder usage=new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH);
            if (Build.VERSION.SDK_INT>=29) usage.setAllowedCapturePolicy(AudioAttributes.ALLOW_CAPTURE_BY_NONE);
            AudioFormat out=new AudioFormat.Builder().setSampleRate(EchoTurn.RATE)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build();
            track=new AudioTrack.Builder().setAudioAttributes(usage.build()).setAudioFormat(out)
                    .setBufferSizeInBytes(count*2).setTransferMode(AudioTrack.MODE_STATIC).build();
            if (track.write(data,0,count)!=count || check()!=EchoTurn.READY) throw new IllegalStateException();
            track.play();
        }
        @Override public boolean hasPlayed(int count) { return track.getPlaybackHeadPosition()>=count; }
        @Override public void closeOutput() {
            AudioTrack old=track;
            track=null;
            if (old==null) return;
            try { old.pause(); } catch (RuntimeException ignored) {}
            try { old.stop(); } catch (RuntimeException ignored) {}
            try { old.release(); } catch (RuntimeException ignored) {}
        }
    }
}
