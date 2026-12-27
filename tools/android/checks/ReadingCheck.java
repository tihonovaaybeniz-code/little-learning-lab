package org.littlelearninglab.voice;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;

/** 用课本原有拼音核对全字表，另用合成帧验证静音和连读不误发奖励。 */
public final class ReadingCheck {
    private static int count;

    static void test(boolean ok, String context) {
        if (!ok) throw new AssertionError(context);
        ++count;
    }

    static int value(String... syllable) {
        return Syllable.indexOf(syllable);
    }

    public static void main(String[] args) throws Exception {
        int cards = 0;
        try (BufferedReader input = new BufferedReader(
                new InputStreamReader(System.in, StandardCharsets.UTF_8))) {
            String row;
            while ((row = input.readLine()) != null) {
                String[] fields = row.split("\t");
                int target = Integer.parseInt(fields[2]);
                test(value(fields[1]) == target, row);
                test(value(fields[1], fields[1]) == target, row);
                ++cards;
            }
        }
        test(cards == 1200, "课本不完整");
        int san = value("s", "ān"), kou = value("k", "ǒu"), kao = value("k", "ào");
        test(san == 2 && kou == 3 && kao != kou, "三、口和靠");
        test(value("l", "ǜ") != value("l", "ù"), "绿和鹿不能通用");
        test(value("s", "ān", "s", "àn") == san, "同音重复");
        test(value("s", "ān", "k", "ǒu") == Syllable.PHRASE, "连读三口");
        test(value("s", "ān", "k") == Syllable.PHRASE, "多余的声母");
        test(value("k", "ǒu", "k", "ào") == Syllable.PHRASE, "口靠混读");
        test(value("s", "ān", "s", "ān", "s", "ān") == Syllable.PHRASE, "三次重复");
        test(value() == Syllable.UNCLEAR, "空白");
        SpeechWindow window = new SpeechWindow();
        short[] frame = new short[SpeechWindow.FRAME];
        for (int i = 0; i < 40; ++i) window.append(frame);
        test(Syllable.read(window, (signal, neutral) -> san) == Syllable.UNCLEAR, "静音不放行");
        for (int i = 0; i < frame.length; ++i) frame[i] = (short)((i % 64 - 32) * 51);
        for (int i = 0; i < 3; ++i) window.append(frame);
        test(!window.hasVoice(), "短促的碰触");
        for (int i = 0; i < 16; ++i) window.append(frame);
        test(window.hasVoice(), "连续的语音");
        test(Syllable.read(window, (signal, neutral) -> san) == san, "初次识别");
        test(Syllable.read(window, (signal, neutral) -> kao) == kao, "不得改掉稳定的靠");
        final int[] call = {0};
        test(Syllable.read(window, (signal, neutral) -> ++call[0] == 1 ? kao : kou) == kou, "短音复听");
        call[0] = 0;
        test(Syllable.read(window, (signal, neutral) -> ++call[0] == 1 ? kao : Syllable.PHRASE)
                == Syllable.PHRASE, "复听出现词组");
        test(Syllable.read(window, (signal, neutral) -> neutral ? value("me") : value("ma")) == value("me"),
                "么的中性复听");
        window.clear();
        test(window.meter == 0, "声音指示应当归零");
        System.out.println("中文跟读字表 " + cards + " 字，合成信号及音节断言 " + count + "，失败 0");
    }
}
