package org.littlelearninglab.voice;

import java.text.Normalizer;

/**
 * 识别器只返回按顺序切分的声母和韵母。须恰好一个音节或同音节重复一次。
 * 不传当前答案，不从任意长句中截取匹配。不考声调，但需要区分“鹿”和“绿”。
 */
final class Syllable {
    // 短促、偏高的单音先做轻微降速。只有完全听不清时才换速，明确的错音不重猜。
    static final float[] SPEEDS = {.925f, 1f, .86f, .75f, 1.15f};
    static final int UNCLEAR = -1, PHRASE = -2;
    private static final String INITIALS = " b p m f d t n l g k h j q x zh ch sh r z c s y w ";
    private static final int MA = indexOf(new String[]{"m", "a"});
    private static final int ME = indexOf(new String[]{"m", "e"});
    private static final int KOU = indexOf(new String[]{"k", "ou"});
    private static final int KAO = indexOf(new String[]{"k", "ao"});
    // 初判 kao 时做保守降速复听，将快读“口”拉回稳定识别区；三档均用通用模型。
    private static final float[] KAO_CHECK = {.77f, .80f, .84f};

    interface Decoder {
        int listen(float[] samples, boolean checkNeutral);
    }

    /** 实机和开发机共用判定，不接收题号、目标字或期望读音。 */
    static int read(SpeechWindow window, Decoder decoder) {
        if (!window.hasVoice()) return UNCLEAR;
        for (float speed : SPEEDS) {
            int result = decoder.listen(window.signal(speed), false);
            if (result == UNCLEAR) continue;
            if (result == MA) {
                // 语料中“么”几乎只出现在词尾。孤立跟读时，先由通用模型判音，再针对
                // ma/me 这对易混的韵母复听。三个相近语速中至少两次得到完整的 me 才改判。
                // 所有单字一视同仁，不能因屏幕显示“么”就把“马”算对。
                int confirmations = 0;
                for (float rate : new float[]{speed, speed * .96f, speed * 1.04f}) {
                    if (decoder.listen(window.signal(rate), true) == ME) confirmations++;
                }
                return confirmations >= 2 ? ME : MA;
            }
            if (result == KAO) {
                // 快读或偏高音的“口”容易被初判为 kao，且“口+靠/烤”快读混读可能同化为双 kao。
                // 仅在初判 kao 时略降速复听：任一档出现 PHRASE 立即拒绝放行；
                // 无 PHRASE 且至少两档明确为 kou 才纠正，其余维持 kao。
                int confirmations = 0;
                for (float factor : KAO_CHECK) {
                    int retry = decoder.listen(window.signal(speed * factor), false);
                    if (retry == PHRASE) return PHRASE;
                    if (retry == KOU) confirmations++;
                }
                return confirmations >= 2 ? KOU : KAO;
            }
            return result;
        }
        return UNCLEAR;
    }

    static String canonical(String token) {
        return Normalizer.normalize(token, Normalizer.Form.NFD)
                .replace("u\u0308", "v").replaceAll("\\p{M}", "");
    }

    static int indexOf(String[] tokens) {
        if (tokens == null || tokens.length == 0) return UNCLEAR;
        if (tokens.length > 4) return PHRASE;
        String leading = "", first = "";
        int count = 0;
        for (String token : tokens) {
            String part = canonical(token);
            if (!part.matches("[a-z]+")) return PHRASE;
            if (INITIALS.contains(" " + part + " ")) {
                if (!leading.isEmpty()) return PHRASE;
                leading = part;
                continue;
            }
            String syllable = leading + part;
            leading = "";
            if (++count > 2 || (!first.isEmpty() && !first.equals(syllable))) return PHRASE;
            first = syllable;
        }
        if (count == 0) return UNCLEAR;
        if (!leading.isEmpty()) return PHRASE;
        for (int i = 0; i < ReadingTable.NAMES.length; ++i) {
            if (ReadingTable.NAMES[i].equals(first)) return i;
        }
        // 有确切的其它音节也不应再变速去猜它。
        return PHRASE;
    }

    private Syllable() {}
}
