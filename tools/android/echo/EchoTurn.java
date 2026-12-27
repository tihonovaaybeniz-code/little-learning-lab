package org.littlelearninglab.echo;

import java.util.Arrays;

/** 一次按键只能产生一次录音及回听。工作线程只接收单声道采样，不接受文字或得分。 */
final class EchoTurn {
    static final int READY=0, STARTING=1, RECORDING=2, PLAYING=3, QUIET=4, UNAVAILABLE=5, DENIED=6;
    static final int RATE=44100, MAX_MS=4000, LIMIT=RATE*4;

    interface Audio {
        long now();
        void waitFrame();
        int check();
        void openInput();
        int read(short[] data, int start, int count);
        void closeInput();
        void openOutput(short[] data, int count);
        boolean hasPlayed(int count);
        void closeOutput();
    }

    private final Audio audio;
    private volatile int status=STARTING;
    private volatile long deadline;
    private volatile boolean cancelled, finish;
    private short[] pcm;

    EchoTurn(Audio device) { audio=device; }

    int state() { return cancelled ? READY : status; }

    int remaining() {
        return state()==RECORDING ? (int)Math.max(0,Math.min(MAX_MS,deadline-audio.now())) : 0;
    }

    void finish() {
        if (state()==RECORDING) finish=true;
    }

    void cancel() {
        cancelled=true;
        clear();
    }

    // 设备句柄、有效采样和释放使用同一把锁。读操作必须非阻塞，切后台不等这一段录满。
    private synchronized void clear() {
        if (pcm!=null) {
            Arrays.fill(pcm,(short)0);
            pcm=null;
        }
        audio.closeInput();
        audio.closeOutput();
    }

    void run() {
        int result=UNAVAILABLE;
        try {
            result=listen();
        } catch (SecurityException denied) {
            result=DENIED;
        } catch (RuntimeException | LinkageError | OutOfMemoryError unavailable) {
            result=UNAVAILABLE;
        } finally {
            clear();
            status=result;
        }
    }

    private int listen() {
        int used=0;
        synchronized(this) {
            if (cancelled) return READY;
            int check=audio.check();
            if (check!=READY) return check;
            pcm=new short[LIMIT];
            deadline=audio.now()+MAX_MS;
            audio.openInput();
            status=RECORDING;
        }
        while (!finish && !cancelled && used<LIMIT && remaining()>0) {
            synchronized(this) {
                if (cancelled) return READY;
                int check=audio.check();
                if (check!=READY) return check;
                int count=audio.read(pcm,used,LIMIT-used);
                if (count<0 || count>LIMIT-used) return UNAVAILABLE;
                used+=count;
            }
            if (!finish && used<LIMIT && remaining()>0) audio.waitFrame();
        }
        synchronized(this) {
            if (cancelled) return READY;
            // 收音与回听绝不重叠。只排除空片，不评价清晰度、发音或相似度。
            audio.closeInput();
            int check=audio.check();
            if (check!=READY) return check;
            if (!audible(pcm,used)) return QUIET;
            audio.openOutput(pcm,used);
            Arrays.fill(pcm,(short)0);
            pcm=null;
            status=PLAYING;
        }
        long until=audio.now()+1000L*used/RATE+900;
        while (!cancelled && audio.now()<until) {
            synchronized(this) {
                if (cancelled) return READY;
                int check=audio.check();
                if (check!=READY) return check;
                if (audio.hasPlayed(used)) return READY;
            }
            audio.waitFrame();
        }
        return cancelled ? READY : UNAVAILABLE;
    }

    private static boolean audible(short[] data,int n) {
        if (n<RATE/6) return false;
        // 连续三帧有声音才播，避免单次点击的瞬态被当作可回放的片段。
        int live=0;
        final int frame=RATE/100;
        for (int pos=0;pos+frame<=n;pos+=frame) {
            long power=0;
            for (int j=pos;j<pos+frame;j++) power+=(long)data[j]*data[j];
            live=power>frame*42L*42L ? live+1 : 0;
            if (live>=3) return true;
        }
        return false;
    }
}
