package org.littlelearninglab.voice;

import java.util.Arrays;

/** 以 20 毫秒为一帧，音量只控制何时停听和提示灯，能否得到邮票由完整音节决定。 */
final class SpeechWindow {
    static final int RATE = 16000;
    static final int FRAME = RATE / 50;
    static final int MAX_FRAMES = 270;
    private static final int END_GAP = 28;
    private final short[] data = new short[FRAME * MAX_FRAMES];
    private int frames, hits, first = -1, last = -1;
    private int floor = 36;
    int meter;

    boolean append(short[] block) {
        int offset = frames * FRAME;
        System.arraycopy(block, 0, data, offset, FRAME);
        double sum = 0, power = 0;
        for (short v : block) {
            sum += v;
            power += (double)v * v;
        }
        double mean = sum / FRAME;
        int rms = (int)Math.sqrt(Math.max(0, power / FRAME - mean * mean));
        // 弱声起读保留下来。多数静音帧不会被开头的一两次轻触抬高阈值。
        int threshold = Math.max(72, floor * 3);
        meter = Math.max(meter * 7 / 10, Math.min(100, (int)(Math.sqrt(rms / 3800.0) * 100)));
        if (rms >= threshold) {
            if (first < 0 || (hits < 4 && frames - last > 10)) {
                first = frames;
                hits = 0;
            }
            hits++;
            last = frames;
        } else if (hits < 4) {
            floor = Math.min(175, (floor * 7 + rms) / 8);
        }
        frames++;
        return frames >= MAX_FRAMES || (hits >= 4 && frames - last > END_GAP);
    }

    boolean hasVoice() {
        return hits >= 4 && last - first >= 3;
    }

    /** 不传递整段候场静音。保留轻辅音和尾音，补齐流式模型需要的前后静音。 */
    float[] signal(float speed) {
        if (!hasVoice()) return new float[0];
        int start = Math.max(0, first - 10) * FRAME;
        int end = Math.min(frames, last + 9) * FRAME;
        int peak = 1;
        for (int i = start; i < end; ++i) peak = Math.max(peak, Math.abs((int)data[i]));
        float scale = Math.min(20f / 32768, .64f / peak);
        int count = (int)((end - start) / speed);
        int prefix = RATE / 4;
        float[] output = new float[prefix + count + RATE * 3 / 4];
        for (int j = 0; j < count; ++j) {
            float p = start + j * speed;
            int i = Math.min((int)p, end - 1);
            int next = Math.min(i + 1, end - 1);
            output[prefix + j] = (data[i] + (data[next] - data[i]) * (p - i)) * scale;
        }
        return output;
    }

    void clear() {
        Arrays.fill(data, (short)0);
        meter = 0;
    }
}
