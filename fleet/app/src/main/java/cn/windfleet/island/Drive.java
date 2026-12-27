package cn.windfleet.island;

import java.util.Random;

/** 按世界距离生成三条路线。错过的星星不扣分，连续错过时下一颗靠近玩家。 */
final class Drive {
    static final float GAP = 20f;
    final int vehicle, terrain, goal, difficulty;
    final long seed;
    final int[] lanes = new int[6];
    int lane = 0, hits, streak, best, misses, passed;
    float x, distance, next = 22, clock, boost, glint, ready = 1.4f, bend, lean;
    boolean fast;
    private final Random rng;

    Drive(int vehicle, int goal, int difficulty, long seed) {
        this.vehicle = vehicle;
        this.goal = goal;
        this.difficulty = difficulty;
        this.seed = seed;
        terrain = Fleet.terrain(vehicle);
        rng = new Random(seed);
        for (int j = 1; j < lanes.length; j++) lanes[j] = generate(lanes[j - 1]);
    }

    private int generate(int prev) {
        if (difficulty < 2 && prev != 0)
            return rng.nextInt(4) == 0 ? prev : 0;
        int value = rng.nextInt(3) - 1;
        if (value == prev && prev == 0)
            value = rng.nextBoolean() ? 1 : -1;
        return value;
    }

    void change(int d) {
        lane = Math.max(-1, Math.min(1, lane + d));
    }

    boolean done() {
        return goal > 0 && hits >= goal;
    }

    float speed() {
        float factor = goal == 0 ? Math.min(3, hits / 10f) : 0;
        return (9.5f + difficulty * 1.85f + factor) * (1 + boost * .43f) * (misses >= 3 ? .77f : 1);
    }

    boolean tick(float dt) {
        if (done())
            return false;
        clock += dt;
        glint = Math.max(0, glint - dt);
        boost += (fast ? 1 - boost : -boost) * Math.min(dt * 5, 1);
        float ease = 1 - (float) Math.exp(-dt * 9);
        float delta = lane - x;
        lean += (Math.max(-1, Math.min(1, delta * 1.6f)) - lean) * ease;
        x += delta * ease;
        if (ready > 0) {
            ready = Math.max(0, ready - dt);
            return false;
        }
        float travel = dt * speed();
        distance = (distance + travel) % 3072;
        bend = .0031f * (float) Math.sin(distance * Math.PI / 128);
        next -= travel;
        if (next > 0)
            return false;
        boolean hit = Math.abs(x - lanes[0]) < .59f;
        if (hit) {
            hits++;
            streak++;
            glint = .56f;
            best = Math.max(best, streak);
            misses = 0;
        } else {
            streak = 0;
            misses++;
        }
        System.arraycopy(lanes, 1, lanes, 0, lanes.length - 1);
        lanes[lanes.length - 1] = generate(lanes[lanes.length - 2]);
        if (misses >= 3)
            lanes[0] = lane;
        passed++;
        next += GAP;
        return hit;
    }

    String save() {
        StringBuilder b = new StringBuilder();
        for (int l : lanes) b.append(l + 1);
        return hits + "," + lane + "," + x + "," + distance + "," + next + "," + passed + "," + best + ","
                + streak + "," + b + "," + misses;
    }

    void load(String text) {
        String[] p = text.split(",");
        hits = Integer.parseInt(p[0]);
        lane = Integer.parseInt(p[1]);
        x = Float.parseFloat(p[2]);
        distance = Float.parseFloat(p[3]);
        next = Float.parseFloat(p[4]);
        passed = Integer.parseInt(p[5]);
        best = Integer.parseInt(p[6]);
        streak = Integer.parseInt(p[7]);
        misses = Integer.parseInt(p[9]);
        for (int i = 0; i < lanes.length; i++) lanes[i] = p[8].charAt(i) - '1';
        // 读取时恢复随机数位置，后续星星顺序不会因为重新打开应用改变。
        if (passed > 0) {
            rng.setSeed(seed);
            int prev = 0;
            for (int i = 0; i < passed + lanes.length - 1; i++) prev = generate(prev);
        }
        ready = 1;
    }
}
