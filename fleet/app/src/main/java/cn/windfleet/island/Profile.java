package cn.windfleet.island;

import android.content.Context;
import android.content.SharedPreferences;
import java.math.BigInteger;

/** 只有本地游戏数据，不申请联网、定位或存储权限。 */
final class Profile {
    final SharedPreferences prefs;
    BigInteger frontier, free;
    boolean speech, effects, slow;
    int difficulty, car, score, record, stickerCount, lastSticker;
    String pending;
    final int[] paints = new int[Fleet.COUNT];
    final boolean[] stickers = new boolean[Fleet.COUNT];

    Profile(Context c) {
        prefs = c.getSharedPreferences("island.v1", Context.MODE_PRIVATE);
        frontier = readKey("frontier");
        free = readKey("practice");
        speech = prefs.getBoolean("speech", true);
        effects = prefs.getBoolean("effects", true);
        slow = prefs.getBoolean("slow", false);
        difficulty = prefs.getInt("difficulty", 1);
        car = prefs.getInt("vehicle", 0);
        score = prefs.getInt("score", 0);
        record
        = prefs.getInt("record", 0);
        lastSticker = prefs.getInt("lastSticker", 0);
        pending = prefs.getString("pending", "");
        String paint = prefs.getString("paints", "");
        for (int i = 0; i < Math.min(paint.length(), paints.length); i++) {
            int color = paint.charAt(i) - 48;
            if (color >= 0 && color < Fleet.PAINTS.length)
                paints[i] = color;
        }
        String mask = prefs.getString("stickers", "");
        for (int i = 0; i < Math.min(mask.length(), Fleet.COUNT); i++) {
            if (mask.charAt(i) == '1') {
                stickers[i] = true;
                stickerCount++;
            }
        }
    }

    private BigInteger readKey(String name) {
        try {
            return new BigInteger(prefs.getString(name, "1")).max(BigInteger.ONE);
        } catch (NumberFormatException e) {
            return BigInteger.ONE;
        }
    }

    void write() {
        StringBuilder mask = new StringBuilder();
        for (boolean seen : stickers) mask.append(seen ? '1' : '0');
        StringBuilder paint = new StringBuilder();
        for (int color : paints) paint.append(color);
        prefs.edit()
                .putString("paints", paint.toString())
                .putString("frontier", frontier.toString())
                .putString("practice", free.toString())
                .putBoolean("speech", speech)
                .putBoolean("effects", effects)
                .putBoolean("slow", slow)
                .putInt("difficulty", difficulty)
                .putInt("vehicle", car)
                .putInt("score", score)
                .putInt("record", record)
                .putString("stickers", mask.toString())
                .putInt("lastSticker", lastSticker)
                .putString("pending", pending)
                .apply();
    }

    int reward(Level level, int favorite) {
        if (level != null) {
            if (level.practice)
                free = free.add(BigInteger.ONE);
            else if (frontier.equals(level.number))
                frontier = frontier.add(BigInteger.ONE);
        }
        int earned = -1;
        // 已拥有的款式顺延到下一个空位，避免收集末期反复抽中同一辆车。
        for (int i = 0; i < stickers.length; i++) {
            int id = (favorite + i) % stickers.length;
            if (!stickers[id]) {
                earned = lastSticker = id;
                stickers[id] = true;
                stickerCount++;
                break;
            }
        }
        score = Math.min(999999999, score + 3);
        write();
        return earned;
    }
}
