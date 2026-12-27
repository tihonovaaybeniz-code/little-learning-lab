package cn.windfleet.island;

import java.math.BigInteger;
import java.util.Arrays;
import java.util.Random;

/** 有限的关内步骤和不设上限的关号分离。回到同一关时可还原原来的车、顺序和路网。 */
final class Level {
    static final int LISTEN = 0, SHADOW = 1, MEMORY = 2, HELP = 3, ORDER = 4, STORY = 5, COUNT = 6,
                     PATTERN = 7, ROUTE = 8, RACE = 9, JIGSAW = 10, PARK = 11;
    static final String[] TITLES = {"听音找车", "影子猜猜", "翻牌配对", "谁来帮忙", "车队排排", "海岛任务",
            "数数车车", "接着排队", "寻宝小路", "追星快跑", "转转拼图", "对号入库"};
    static final String[] CUES = {"find", "shade", "pairs", "use", "order", "story", "count", "pattern",
            "path", "race", "puzzle", "park"};
    static final String[] HINTS = {"听一听，找出这辆车", "这是谁的影子？", "记住位置，找出两张相同的牌",
            "选出能帮忙的伙伴", "照着顺序，依次点车车", "按任务选择车车", "数一数，一共有几个？",
            "下一个轮到谁？", "沿相邻的格子，走到礼物旁", "左右换道，收集星星",
            "点一块转一转，拼出完整的图", "选车，再点对应的车位"};
    static final String[] STORIES = {"海边通车啦", "丰收的麦田", "风后清障", "果园送货", "海上运动会",
            "雪天上学", "港口搬家", "花开展览", "汽车修理铺", "山顶探险", "小岛大扫除", "游园会开张"};
    static final int[][] TEAMS = {{0, 1, 4, 8}, {25, 26, 27, 28}, {3, 69, 56}, {31, 70, 82},
            {32, 33, 37, 21}, {59, 9, 8}, {36, 68, 53}, {30, 85, 15}, {19, 62, 10}, {88, 55, 94},
            {58, 63, 57, 56}, {86, 80, 87}};
    static final int[] MAP = {
            LISTEN, SHADOW, MEMORY, HELP, RACE, STORY, COUNT, ORDER, JIGSAW, PARK, PATTERN, ROUTE};
    static final int[] HEROES = {0, 10, 8, 16, 9, 27, 42, 24, 48, 23, 40, 65};
    static final BigInteger SIX = BigInteger.valueOf(6), DOZEN = BigInteger.valueOf(12);

    static int mod(BigInteger n, int d) {
        return n.mod(BigInteger.valueOf(d)).intValue();
    }

    static int modeFor(BigInteger number) {
        BigInteger n = number.subtract(BigInteger.ONE);
        int slot = mod(n, 12), cycle = mod(n.divide(DOZEN), 12);
        return MAP[(slot + cycle * 5) % 12];
    }

    static int tier(BigInteger number, int setting) {
        if (setting == 0)
            return 0;
        if (setting == 2)
            return 2;
        return number.compareTo(DOZEN) <= 0 ? 0 : number.compareTo(BigInteger.valueOf(36)) <= 0 ? 1 : 2;
    }

    static long mix(BigInteger key, int mode, int turn) {
        long h = 0x9E3779B97F4A7C15L ^ (13961L * mode + turn);
        for (byte b : key.toByteArray()) {
            h ^= (b & 255);
            h *= 0x100000001b3L;
            h ^= h >>> 29;
        }
        return h ^ (h << 19);
    }

    final BigInteger number;
    final int mode, difficulty, round, rounds, story;
    final long seed;
    final boolean practice;
    int target, answer, cols, rows, start, end, pairCount;
    int[] choices = {}, sample = {};
    boolean[] blocked = {};
    private final Random r;

    Level(BigInteger number, int mode, int difficulty, int round, boolean practice) {
        if (number.signum() < 1 || difficulty < 0 || difficulty > 2 || mode < 0 || mode >= TITLES.length)
            throw new IllegalArgumentException("无效关卡");
        this.number = number;
        this.mode = mode;
        this.difficulty = difficulty;
        this.round = round;
        this.practice = practice;
        seed = mix(number, mode, round) ^ (practice ? 0x4571CB36A113L : 0);
        r = new Random(seed);
        story = practice ? mod(number.subtract(BigInteger.ONE), 12)
                         : mod(number.subtract(BigInteger.ONE).divide(DOZEN), 12);
        rounds = switch (mode) {
            case STORY -> TEAMS[story].length;
            case LISTEN, SHADOW, HELP, COUNT, PATTERN -> difficulty == 0 ? 2 : 3;
            default -> 1;
        };
        if (round < 0 || round >= rounds)
            throw new IllegalArgumentException("轮次超出范围");
        int n = difficulty == 0 ? 3 : 4;
        // 前几关选择轮廓差别较大的熟悉车型，后续关卡覆盖整套车库。
        boolean first = !practice && number.compareTo(DOZEN) <= 0;
        int step = (mod(number, 12) + round * 5 + 11) % 12;
        int series = new Random(mix(number, mode, 33)).nextInt(Fleet.COUNT);
        target = first ? HEROES[step] : (series + round * 31) % Fleet.COUNT;
        switch (mode) {
            case STORY -> {
                int[] team = TEAMS[story];
                target = team[round];
                choices = team.clone();
                shuffle(choices);
                sample = team.clone();
            }
            case LISTEN, HELP, SHADOW -> choices = vehicles(n);
            case MEMORY -> {
                pairCount = 3 + difficulty;
                int[] p = vehicles(pairCount);
                choices = new int[pairCount * 2];
                cols = pairCount;
                rows = 2;
                for (int i = 0; i < choices.length; i++) choices[i] = p[i % p.length];
                shuffle(choices);
            }
            case ORDER, PARK -> {
                choices = vehicles((mode == PARK ? 2 : 3) + difficulty);
                sample = choices.clone();
                shuffle(sample);
                if (Arrays.equals(choices, sample))
                    swap(sample, 0, 1);
            }
            case COUNT -> {
                answer = 1 + r.nextInt(3 + difficulty * 2);
                int total = 4 + difficulty * 2;
                int[] types = vehicles(3);
                sample = new int[total];
                for (int i = 0; i < total; i++) sample[i] = i < answer ? target : other(types);
                shuffle(sample);
                int low = Math.min(total - 2, Math.max(1, answer - r.nextInt(3)));
                choices = new int[] {low, low + 1, low + 2};
                shuffle(choices);
            }
            case PATTERN -> {
                choices = vehicles(n);
                int[] pattern = switch (difficulty) {
                    case 0 -> new int[] {0, 1};
                    case 1 -> new int[] {0, 1, 2};
                    default -> r.nextBoolean() ? new int[] {0, 0, 1} : new int[] {0, 1, 1};
                };
                int pos = r.nextInt(pattern.length);
                sample = new int[pattern.length * 2];
                for (int i = 0; i < sample.length; i++)
                    sample[i] = choices[pattern[(i + pos) % pattern.length]];
                target = sample[0];
                shuffle(choices);
            }
            case ROUTE -> {
                target = new int[] {10, 12, 9, 77, 73, 88, 67, 80}[r.nextInt(8)];
                cols = 4 + difficulty;
                rows = difficulty == 0 ? 3 : 4;
                start = r.nextInt(rows) * cols;
                end = cols - 1 + cols * r.nextInt(rows);
                blocked = new boolean[cols * rows];
                carve();
            }
            case RACE -> {
                answer = 6 + difficulty * 2;
                if (first)
                    target = 9;
            }
            case JIGSAW -> {
                cols = difficulty == 0 ? 2 : 3;
                rows = 2;
                sample = new int[cols * rows];
                for (int i = 0; i < sample.length; i++)
                    sample[i] = difficulty == 0 ? 3 * (i % 2) : r.nextInt(4);
                if (difficulty == 0)
                    shuffle(sample);
                if (allZero(sample))
                    sample[r.nextInt(sample.length)] = 3;
            }
            default -> throw new AssertionError();
        }
        if (mode != COUNT && mode != RACE)
            answer = target;
    }

    Level next() {
        return new Level(number, mode, difficulty, round + 1, practice);
    }

    private static boolean allZero(int[] a) {
        for (int x : a)
            if (x != 0)
                return false;
        return true;
    }

    private static void swap(int[] a, int i, int j) {
        int v = a[i];
        a[i] = a[j];
        a[j] = v;
    }

    private void shuffle(int[] a) {
        for (int i = a.length - 1; i > 0; i--) swap(a, i, r.nextInt(i + 1));
    }

    private int other(int[] ids) {
        for (int i = 0; i < ids.length; i++)
            if (ids[i] != target && r.nextBoolean())
                return ids[i];
        for (int id : ids)
            if (id != target)
                return id;
        throw new AssertionError();
    }

    // 一组选项只取每类车中的一个。跨类的近似造型另行排除，避免剪影题出现两个可接受答案。
    static int family(int i) {
        return switch (i) {
            case 20, 41 -> 200;
            case 21, 37 -> 201;
            case 23, 73, 74, 79 -> 202;
            case 12, 18, 10, 88, 90, 93, 14 -> 203;
            case 17, 64, 67, 68, 71, 13, 62 -> 204;
            case 30, 57, 61, 66 -> 205;
            case 8, 9, 11, 15, 84, 87, 50, 51, 55, 52 -> 206;
            case 0, 3, 60, 19 -> 207;
            case 16, 22 -> 208;
            case 40, 45, 43, 44, 95 -> 209;
            case 6, 7, 5 -> 210;
            case 1, 31, 70, 69, 58, 63 -> 211;
            case 25, 26, 27, 28, 29, 24 -> 212;
            default -> i;
        };
    }

    static boolean compatible(int a, int b, int mode, int difficulty) {
        if (a / 8 == b / 8 || family(a) == family(b))
            return false;
        // 只看轮廓的题目不能靠颜色或细节区分。桌面预先计算透明图的交并比，手机只查表。
        return mode != SHADOW && mode != PARK || Contours.distinct(a, b, difficulty);
    }

    private int[] vehicles(int n) {
        int[] p = new int[n];
        p[0] = target;
        int[] ids = new int[Fleet.COUNT];
        for (int i = 0; i < ids.length; i++) ids[i] = i;
        shuffle(ids);
        int count = 1;
    candidate:
        for (int id : ids) {
            for (int k = 0; k < count; k++)
                if (!compatible(p[k], id, mode, difficulty))
                    continue candidate;
            p[count++] = id;
            if (count == n)
                break;
        }
        if (count != n)
            throw new AssertionError("没有足够的车型");
        shuffle(p);
        return p;
    }

    /** 先铺一条贯通的路，再随机打开岔路。任何一步均可回头，不会因为走错路而卡死。 */
    private void carve() {
        Arrays.fill(blocked, true);
        int y = start / cols;
        for (int x = 0; x < cols; x++) {
            int next = x == cols - 1 ? end / cols : x == 0 ? y : r.nextInt(rows);
            blocked[y * cols + x] = false;
            while (y != next) {
                y += Integer.signum(next - y);
                blocked[y * cols + x] = false;
            }
        }
        for (int i = 0; i < blocked.length; i++)
            if (r.nextInt(100) < 18)
                blocked[i] = false;
    }

    boolean neighbor(int a, int b) {
        return a >= 0 && b >= 0 && a < blocked.length && b < blocked.length && !blocked[b]
                && Math.abs(a / cols - b / cols) + Math.abs(a % cols - b % cols) == 1;
    }

    int shortest(int here) {
        if (here == end)
            return end;
        int[] queue = new int[blocked.length], prev = new int[blocked.length];
        Arrays.fill(prev, -1);
        queue[0] = end;
        prev[end] = end;
        for (int i = 0, n = 1; i < n; i++) {
            int p = queue[i];
            for (int d : new int[] {-cols, cols, 1, -1}) {
                int q = p + d;
                if (neighbor(p, q) && prev[q] < 0) {
                    prev[q] = p;
                    queue[n++] = q;
                    if (q == here)
                        return p;
                }
            }
        }
        return -1;
    }
}
