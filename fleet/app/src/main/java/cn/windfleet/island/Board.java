package cn.windfleet.island;

import static cn.windfleet.island.Level.*;

/** 纯逻辑回合。手势只报告选项编号，计分和判题不依赖屏幕尺寸或绘制帧率。 */
final class Board {
    static final int IGNORED = 0, STARTED = 1, CORRECT = 2, WRONG = 3, FINISHED = 4, TURNED = 5, UNDONE = 6;
    final Level level;
    final boolean[] used;
    final int[] angles, trail;
    int steps, car, chosen = -1, second = -1, wrong = -1, last = -1, mistakes, count;
    boolean finished;
    float preview, wait, idle, red, flash;

    Board(Level l) {
        level = l;
        used = new boolean[l.choices.length];
        angles = l.mode == JIGSAW ? l.sample.clone() : new int[0];
        trail = new int[l.blocked.length + 1];
        trail[0] = car = l.start;
        if (l.mode == MEMORY)
            preview = 4.5f + l.difficulty * .65f;
    }

    int goal() {
        return switch (level.mode) {
            case MEMORY -> level.pairCount;
            case ORDER, PARK -> level.choices.length;
            case JIGSAW -> angles.length;
            case ROUTE -> 1;
            default -> level.rounds;
        };
    }

    int progress() {
        if (level.mode == JIGSAW) {
            int n = 0;
            for (int a : angles)
                if (a == 0)
                    n++;
            return n;
        }
        return switch (level.mode) {
            case ORDER, PARK, MEMORY -> count;
            case ROUTE -> finished ? 1 : 0;
            default -> level.round + (finished ? 1 : 0);
        };
    }

    boolean shown(int i) {
        return used[i] || preview > 0 || chosen == i || second == i;
    }

    void tick(float dt) {
        if (finished)
            return;
        preview = Math.max(0, preview - dt);
        red = Math.max(0, red - dt);
        flash = Math.max(0, flash - dt);
        if (wait > 0) {
            wait = Math.max(0, wait - dt);
            if (wait == 0) {
                chosen = second = -1;
            }
        } else if (preview == 0)
            idle += dt;
    }

    int miss(int i) {
        mistakes++;
        wrong = i;
        red = .48f;
        idle = mistakes >= 2 ? 7 : 1;
        return WRONG;
    }

    int good(int i, boolean done) {
        flash = .45f;
        last = i;
        red = 0;
        idle = 0;
        mistakes = 0;
        finished = done;
        return done ? FINISHED : CORRECT;
    }

    int press(int i) {
        if (finished || wait > 0 || i < 0)
            return IGNORED;
        Level l = level;
        if (l.mode == ROUTE) {
            if (i >= l.blocked.length || car == i)
                return IGNORED;
            if (!l.neighbor(car, i))
                return miss(i);
            for (int j = 0; j < steps; j++)
                if (trail[j] == i) {
                    car = i;
                    steps = j;
                    idle = 0;
                    return UNDONE;
                }
            car = i;
            trail[++steps] = i;
            return good(i, car == l.end);
        }
        if (l.mode == JIGSAW) {
            if (i >= angles.length || angles[i] == 0)
                return IGNORED;
            angles[i] = (angles[i] + 1) % 4;
            idle = 0;
            last = i;
            if (angles[i] != 0)
                return TURNED;
            return good(i, progress() == goal());
        }
        if (i >= used.length || used[i])
            return IGNORED;
        int id = l.choices[i];
        switch (l.mode) {
            case MEMORY:
                if (preview > 0)
                    return IGNORED;
                if (chosen == i)
                    return IGNORED;
                if (chosen < 0) {
                    chosen = i;
                    idle = 0;
                    return STARTED;
                }
                if (l.choices[chosen] != id) {
                    second = i;
                    wait = .92f;
                    return miss(i);
                }
                used[i] = used[chosen] = true;
                chosen = -1;
                return good(i, ++count == l.pairCount);
            case PARK:
                chosen = chosen == i ? -1 : i;
                idle = 0;
                return STARTED;
            case ORDER:
                if (id != l.sample[count])
                    return miss(i);
                used[i] = true;
                return good(i, ++count == l.sample.length);
            default:
                if (id != l.answer)
                    return miss(i);
                used[i] = true;
                return good(i, true);
        }
    }

    int park(int bay) {
        if (level.mode != PARK || finished || chosen < 0 || bay < 0 || bay >= used.length)
            return IGNORED;
        if (level.sample[bay] != level.choices[chosen])
            return miss(bay);
        int pick = chosen;
        used[pick] = true;
        chosen = -1;
        return good(pick, ++count == used.length);
    }

    boolean filled(int bay) {
        return used[index(level.sample[bay])];
    }

    int index(int value) {
        for (int i = 0; i < used.length; i++)
            if (level.choices[i] == value)
                return i;
        return -1;
    }

    int advice() {
        if (finished)
            return -1;
        switch (level.mode) {
            case MEMORY:
                for (int i = 0; i < used.length; i++)
                    if (!used[i] && i != chosen
                            && (chosen < 0 || level.choices[i] == level.choices[chosen]))
                        return i;
                return -1;
            case PARK:
                if (chosen >= 0)
                    for (int i = 0; i < used.length; i++)
                        if (level.choices[chosen] == level.sample[i])
                            return i;
                for (int i = 0; i < used.length; i++)
                    if (!used[i])
                        return i;
                return -1;
            case JIGSAW:
                for (int i = 0; i < angles.length; i++)
                    if (angles[i] != 0)
                        return i;
                return -1;
            case ROUTE:
                return level.shortest(car);
            case ORDER:
                return index(level.sample[count]);
            default:
                return index(level.answer);
        }
    }

    void backOne() {
        if (finished || level.mode != ROUTE || steps <= 0)
            return;
        car = trail[--steps];
        idle = 0;
        red = 0;
    }

    /** 仅存逻辑状态。临时错误提示和翻错的牌不会跨进程滞留。 */
    String save() {
        StringBuilder b = new StringBuilder();
        for (boolean x : used) b.append(x ? '1' : '0');
        b.append(':');
        for (int a : angles) b.append(a);
        b.append(':');
        for (int i = 1; i <= steps; i++) b.append(trail[i]).append(',');
        b.append(':').append(preview > 0 ? 1 : 0);
        return b.toString();
    }

    void load(String text) {
        String[] p = text.split(":", -1);
        if (p.length != 4 || p[0].length() != used.length || p[1].length() != angles.length)
            return;
        for (int i = 0; i < used.length; i++) {
            used[i] = p[0].charAt(i) == '1';
            if (used[i])
                count++;
        }
        if (level.mode == MEMORY) {
            count /= 2;
            if (p[3].equals("0"))
                preview = 0;
        }
        for (int i = 0; i < angles.length; i++) angles[i] = (p[1].charAt(i) - '0') & 3;
        if (level.mode == ROUTE && !p[2].isEmpty())
            for (String node : p[2].split(",")) press(Integer.parseInt(node));
        // 单选的进度表示整关轮次，不能据此判断本轮是否已答对。已完成的回合由上层推进一次。
        finished = switch (level.mode) {
            case MEMORY, ORDER, PARK, JIGSAW -> progress() == goal();
            case ROUTE -> car == level.end;
            case RACE -> false;
            default -> used[index(level.answer)];
        };
    }
}
