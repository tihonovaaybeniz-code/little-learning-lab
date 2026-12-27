package cn.windfleet.island;

import static cn.windfleet.island.Level.*;

import java.util.HashMap;
import java.util.Map;
import java.util.Random;

/** 音效分组和台词轮换独立于关卡随机数，不改变出题或存档。 */
final class SoundPlan {
    static final String[] LOOPS = {"roadLoop", "seaLoop", "skyLoop", "railLoop"};
    static final String[] MATERIALS = {"press", "turn", "win", "oops", "cheer", "roll", "swish",
            "collect", "sticker", "paint", "dig", "boat", "air", "water", "pedal", "rotor", "train"};
    private final Random random;
    private final Map<String, Integer> previous = new HashMap<>();

    SoundPlan(Random random) {
        this.random = random;
    }

    static int count(String group) {
        return switch (group) {
            case "press", "win", "collect" -> 4;
            case "oops", "swish", "turn" -> 3;
            default -> 2;
        };
    }

    // 同一组连续使用时排除上次的下标，不用反复抽取。
    private int next(String group, int size) {
        Integer last = previous.get(group);
        int index = random.nextInt(last == null ? size : size - 1);
        if (last != null && index >= last)
            index++;
        previous.put(group, index);
        return index;
    }

    String material(String group) {
        return group + next("fx/" + group, count(group));
    }

    String line(String group) {
        int number = switch (group) {
            case "win", "again", "correct", "nice" -> 4;
            case "pair", "done", "hint", "match" -> 3;
            default -> 2;
        };
        int choice = next("voice/" + group, number);
        return choice == 0 ? group : group + choice;
    }

    String praise(int mode) {
        return line(switch (mode) {
            case LISTEN, SHADOW, HELP, PATTERN, STORY -> "correct";
            case ORDER -> "match";
            case ROUTE -> "routeDone";
            case JIGSAW -> "puzzleDone";
            case PARK -> "parked";
            default -> "nice";
        });
    }

    static String motion(int id) {
        // 特种车辆先于大类。比如救援直升机属于救援队，也有旋翼。
        return switch (id) {
            case 20, 41, 47 -> "rotor";
            case 16, 30, 57, 61 -> "water";
            case 39, 72, 75 -> "pedal";
            case 87 -> "train";
            default -> switch (Fleet.terrain(id)) {
                case Fleet.SEA -> "boat";
                case Fleet.SKY -> "air";
                case Fleet.RAIL -> "train";
                default -> id < 8 || (id >= 24 && id < 30) || id == 56 || id == 59 || id == 60
                        ? "dig" : "roll";
            };
        };
    }

    static float gain(String group) {
        return switch (group) {
            case "press" -> .48f;
            case "turn", "swish" -> .43f;
            case "cheer" -> .40f;
            case "oops" -> .46f;
            case "sticker", "collect", "win", "paint" -> .62f;
            default -> .53f;
        };
    }
}
