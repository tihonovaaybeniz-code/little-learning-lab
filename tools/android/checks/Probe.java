package org.littlelearninglab.voice;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.BufferedInputStream;
import java.io.BufferedOutputStream;
import java.nio.charset.StandardCharsets;

/** 只在开发机按原样运行安卓的断句和整音节判定，供合成样本试验。 */
public final class Probe {
    public static void main(String[] args) throws Exception {
        DataInputStream in = new DataInputStream(new BufferedInputStream(System.in));
        DataOutputStream out = new DataOutputStream(new BufferedOutputStream(System.out));
        while (true) {
            int frames = in.readInt();
            if (frames < 0) return;
            SpeechWindow window = new SpeechWindow();
            short[] block = new short[SpeechWindow.FRAME];
            boolean end = false;
            for (int f = 0; f < frames; f++) {
                for (int i = 0; i < block.length; i++) block[i] = in.readShort();
                if (!end) end = window.append(block);
            }
            int result = Syllable.read(window, (audio, neutral) -> {
                try {
                    out.writeInt(neutral ? audio.length + 1000000 : audio.length);
                    for (float v : audio) out.writeFloat(v);
                    out.flush();
                    byte[] answer = new byte[in.readInt()];
                    in.readFully(answer);
                    return Syllable.indexOf(answer.length == 0 ? new String[0] :
                            new String(answer, StandardCharsets.UTF_8).split(" "));
                } catch (java.io.IOException ex) {
                    throw new IllegalStateException(ex);
                }
            });
            window.clear();
            out.writeInt(0);
            // 对游戏而言整句和未听清都只请求重试，屏蔽内部的两个原因码。
            out.writeInt(result >= 0 ? result : -1);
            out.flush();
        }
    }
}
