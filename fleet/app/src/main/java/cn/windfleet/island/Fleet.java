package cn.windfleet.island;

import java.io.*;
import java.nio.charset.StandardCharsets;

/** 关卡、图鉴、模型和发音共用固定编号。组内顺序同时是存档协议。 */
public final class Fleet {
    public static final int COUNT = 96, SIZE = 8;
    public static final String[] GROUPS = {"工程工地", "城市出行", "救援伙伴", "麦穗农场", "海湾码头",
            "云朵机场", "铁道之旅", "小镇服务", "货运中心", "骑行乐园", "热闹集市", "探险营地"};
    public static final int[] FEATURED = {0, 9, 16, 27, 32, 40, 48, 56, 68, 74, 80, 88};
    public static final int ROAD = 0, SEA = 1, SKY = 2, RAIL = 3;

    static final int[] PAINTS = {
            0, 0xF14D47, 0xFF9126, 0xFFD32C, 0x4ABB60, 0x14BFBA, 0x2088EF, 0xA15BEB, 0xF87FB0};
    static final String[] COLORS = {
            "原色", "珊瑚红", "橘子橙", "柠檬黄", "青草绿", "薄荷青", "天空蓝", "葡萄紫", "桃花粉"};
    public final int id, paint;
    public final String name, purpose, pinyin;

    private Fleet(int index, String row) {
        String[] cell = row.split("[|]");
        id = index;
        name = cell[0];
        paint = Integer.parseInt(cell[1], 16);
        purpose = cell[2];
        pinyin = cell[3];
    }

    private Fleet(Fleet base, int hue) {
        id = base.id;
        name = base.name;
        purpose = base.purpose;
        pinyin = base.pinyin;
        paint = hue;
    }

    Fleet repainted(int color) {
        return color == 0 ? this : new Fleet(this, PAINTS[color]);
    }

    public static Fleet[] read(InputStream in) throws IOException {
        Fleet[] fleet = new Fleet[COUNT];
        try (BufferedReader r = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8))) {
            int i = 0;
            for (String line; (line = r.readLine()) != null;) fleet[i] = new Fleet(i++, line);
            if (i != COUNT)
                throw new IOException("车辆表不完整");
        }
        return fleet;
    }

    static final String[] SCENES = {
            "garage", "station", "construction", "field", "port", "airport", "rail", "wild"};

    static int scene(int id) {
        if (id == 20 || id == 95)
            return 5;
        if (id == 21 || id == 93)
            return 4;
        return switch (id / 8) {
            case 0, 8 -> 2;
            case 3 -> 3;
            case 4 -> 4;
            case 5 -> 5;
            case 6 -> 6;
            case 11 -> 7;
            case 9 -> 0;
            default -> 1;
        };
    }

    public static int terrain(int id) {
        if (id / 8 == 4 || id == 21 || id == 93)
            return SEA;
        if (id / 8 == 5 || id == 20 || id == 95 || id == 94)
            return SKY;
        if (id / 8 == 6)
            return RAIL;
        return ROAD;
    }
}
