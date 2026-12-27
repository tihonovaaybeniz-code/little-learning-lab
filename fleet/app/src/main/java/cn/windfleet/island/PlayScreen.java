package cn.windfleet.island;

import static cn.windfleet.island.Game.*;
import static cn.windfleet.island.Level.*;
import static java.lang.Math.*;

import android.graphics.*;

/** 立体车以透明卡片进入认知游戏，各类题面共用语音、提示、反馈和暂停入口。 */
final class PlayScreen extends Menus {
    private Board b;
    private Level l;
    private int guide = -1;
    private Board previousBoard;
    private final int[] oldFace = new int[12];
    private final float[] changedAt = new float[12];

    // 只记录上一帧图案，判题仍以逻辑状态为准，快速点击不会被动画吞掉。
    private float transition(int index, int state, float duration) {
        if (oldFace[index] != state) {
            oldFace[index] = state;
            changedAt[index] = g.time;
        }
        return g.profile.slow ? 1 : min(1, (g.time - changedAt[index]) / duration);
    }

    PlayScreen(Game g) {
        super(g);
    }

    void paint(Canvas canvas) {
        layout(canvas);
        switch (g.page) {
            case HOME_PAGE -> home();
            case CAROUSEL -> gallery();
            case CATEGORIES -> cards(false);
            case ARCADE -> cards(true);
            case ALBUM -> album();
            case MAP_PAGE -> map();
            case INTRO -> story();
            case GAME -> task();
            case DRIVING -> driving();
            case WIN -> victory();
        }
        if (g.overlay != 0)
            overlay();
        if (g.toastTime > 0) {
            float width = min(span - 40, Math.max(320, g.toast.length() * 31 + 67));
            float py = g.overlay != 0 ? ym : h * .809f;
            box(xm, py, width, 76, 40, 0xEE163E57);
            text(g.toast, xm, py, 30, width - 36, WHITE);
        }
    }

    private void task() {
        b = g.board;
        l = b.level;
        if (previousBoard != b) {
            previousBoard = b;
            java.util.Arrays.fill(changedAt, -10);
            for (int i = 0; i < oldFace.length; i++)
                oldFace[i] = l.mode == MEMORY && i < l.choices.length && b.shown(i) ? 1
                        : l.mode == JIGSAW && i < b.angles.length                   ? b.angles[i]
                                                                                    : 0;
        }
        guide = b.idle >= (l.difficulty == 0 ? 7 : 11) ? b.advice() : -1;
        bg("meadow");
        grad(xm, h * .5f, w, h, 0, 0x0088EAFB, 0x358ADECC);
        header(l.mode == STORY ? STORIES[l.story] : TITLES[l.mode], true);
        float y = top + button * .5f;
        if (l.mode == ROUTE) {
            round("undo", "后退一步", left + button * 1.785f, y, button * .87f, RETURN, TEAL);
        } else {
            int steps = b.goal(), n = b.progress();
            float rw = min(198, span * .174f);
            badge(left + button + rw * .5f + 21, y, rw, 68, n + " / " + steps, STAR);
        }
        round("hint", "提示", right - button * 1.713f, y, button * .91f, HINT, 0xFFE69A14);
        switch (l.mode) {
            case MEMORY -> memory();
            case COUNT -> amount();
            case ORDER, PATTERN -> lineUp();
            case ROUTE -> route();
            case JIGSAW -> pieces();
            case PARK -> park();
            case SHADOW -> {
                question(HINTS[l.mode], h * .216f, 510);
                panel(xm, h * .373f, 312, 146, 40, 0xFFD9F8FD);
                fit(car(l.target), xm, h * .373f, 253, 133, 1);
                choices(h * .669f, 253);
            }
            default -> {
                question(g.prompt(), h * .275f, Math.max(494, Math.min(991, span * .817f)));
                choices(h * .613f, 321);
            }
        }
        if (l.mode != ROUTE && l.mode != JIGSAW) {
            String status = null;
            if (b.finished)
                status = (l.mode == LISTEN || l.mode == HELP || l.mode == STORY || l.mode == SHADOW)
                        ? "答对啦，是" + g.fleet[l.target].name + "！"
                        : "做得好！";
            else if (b.red > 0)
                status = "再试一次";
            else if (b.flash > 0)
                status = l.mode == MEMORY ? "配对成功！" : "真棒！";
            else if (guide >= 0)
                status = "看看发光的地方";
            else if (l.mode == MEMORY && b.preview > 0) {
                button("ready", "记好啦", xm, bottom - 47, 247, 82, TEAL, CHECK);
                return;
            } else if (l.mode == STORY)
                status = "任务  " + (l.round + 1) + "  /  " + l.rounds;
            else if (l.mode == PARK)
                status = b.chosen < 0 ? "拖一拖，或先点一辆车" : "再点对应的车位";
            else if (l.mode == ORDER)
                status = "从左到右，轮到第 " + (b.count + 1) + " 辆";
            else if (l.mode == PATTERN)
                status = "找一找重复的顺序";
            else if (l.mode == MEMORY)
                status = "找出相同的两张牌";
            else if (l.mode != COUNT)
                status = l.practice ? "选一张车车卡片" : "第 " + shortNum(l.number) + " 关";
            if (status != null) {
                float size = max(200, status.length() * 31 + 60);
                box(xm, bottom - 43, size, 61, 31, b.finished || b.flash > 0 ? 0xED078B79 : 0xBE1C535B);
                text(status, xm, bottom - 43, 29, size - 37, WHITE);
            }
        }
        if (g.drag >= 0 && l.mode == PARK) {
            fit(car(l.choices[g.drag]), g.dragX, g.dragY - 33, 252, 159, 0);
        }
    }

    private void question(String label, float y, float width) {
        width = min(width, span - 68);
        panel(xm, y, width, 83, 42, 0xFFFFFEF7);
        circle(xm - width / 2 + 48, y, 31, 0xFFDBF4FC);
        icon(g.profile.speech ? SOUND : SILENCE, xm - width / 2 + 48, y, 47, BLUE);
        text(label, xm + 28, y, 35, width - 119, INK);
        hot("repeat", "重听题目", xm, y, width, 84);
    }

    private void highlight(float x, float y, float width, float height, float r) {
        float pulse = 2 + (float) sin(g.time * 6.41f) * 2;
        edge(x, y, width + 10 + pulse, height + 10 + pulse, r + 6, 0x90FFFFFF, 6);
        edge(x, y, width + 3, height + 3, r + 4, GOLD, 7);
    }

    private void face(int i, float x, float y, float width, float height, boolean memory) {
        String key = "answer" + i;
        int id = l.choices[i];
        boolean success = b.used[i];
        float r = min(width, height) * .137f;
        float dy = down(key);
        if (b.red > 0 && b.wrong == i)
            x += sin(b.red * 41) * 6;
        y += dy;
        panel(x, y, width, height, r, success ? 0xFFE2FFE3 : 0xFFFFFEF6);
        if (success)
            edge(x, y, width - 5, height - 5, r, TEAL, 6);
        float imageH = height * .66f;
        toy(id, x, y - height * .093f, width * .88f, imageH);
        float maxSize = memory ? 28 : 33;
        text(g.fleet[id].name, x, y + height * .327f, maxSize, width - 20, success ? 0xFF0E8268 : INK);
        if (success) {
            float rad = memory ? 21 : 29;
            circle(x + width / 2 - 12, y - height / 2 + 15, rad + 4, WHITE);
            circle(x + width / 2 - 12, y - height / 2 + 15, rad, TEAL);
            icon(CHECK, x + width / 2 - 12, y - height / 2 + 15, rad * 1.62f, WHITE);
        }
        if (guide == i && !success)
            highlight(x, y, width, height, r);
        if (!success)
            hot(key, g.fleet[id].name, x, y, width, height);
    }

    private void choices(float y, float height) {
        int n = l.choices.length;
        float dx = min(362, (span - 64) / n);
        for (int i = 0; i < n; i++)
            face(i, xm + (i - (n - 1) * .5f) * dx, y, dx - 21, min(height, dx * .934f), false);
    }

    private void memory() {
        boolean preview = b.preview > 0;
        question(preview ? "看看车车在哪里" : "翻开两张一样的牌", h * .216f, 510);
        float dx = min(306, (span - 75) / l.cols);
        float dy = min(h * .273f, dx * 1.021f);
        for (int i = 0; i < l.choices.length; i++) {
            float x = xm + (i % l.cols - (l.cols - 1) * .5f) * dx;
            float y = h * .562f + (i / l.cols - .5f) * dy;
            float width = dx - 17, height = dy - 16;
            boolean faceUp = b.shown(i);
            float t = transition(i, faceUp ? 1 : 0, .213f);
            c.save();
            if (t < 1)
                c.scale(.025f + .975f * abs((float) cos(t * PI)), 1, x, y);
            if (faceUp == (t >= .5f))
                face(i, x, y, width, height, true);
            else {
                float r = 28;
                panel(x, y, width, height, r, WHITE);
                grad(x, y, width - 9, height - 9, r, 0xFF60DDE6, 0xFF2585DA);
                edge(x, y, width - 28, height - 28, r - 10, 0xB5CCF7FF, 3);
                for (int k = -1; k <= 1; k += 2)
                    for (int j = -1; j <= 1; j += 2)
                        star(x + k * width * .307f, y + j * height * .294f, 6, 0xA8B9EFFF);
                medal(x, y - 3, min(height, width) * .244f);
                if (guide == i)
                    highlight(x, y, width, height, r);
                hot("answer" + i, "第 " + (i + 1) + " 张牌", x, y, width, height);
            }
            c.restore();
        }
    }

    private void lineUp() {
        boolean sequence = l.mode == ORDER;
        question(HINTS[l.mode], h * .209f, 603);
        int n = l.sample.length + (sequence ? 0 : 1);
        float step = min(181, (span - 85) / n);
        float y = h * .377f;
        for (int i = 0; i < n; i++) {
            float x = xm + (i - (n - 1) * .5f) * step;
            boolean complete = sequence && i < b.count;
            box(x, y, step - 11, 131, 25, complete ? 0xFFCDF9DF : 0xF7FFFFFA);
            if (sequence && b.count == i)
                edge(x, y, step - 11, 131, 25, SUN, 6);
            if (!sequence && i == n - 1 && !b.finished)
                text("?", x, y, 79, step - 20, CORAL);
            else {
                int id = i == l.sample.length ? l.target : l.sample[i];
                fit(car(id), x, y, step - 20, 106, 0);
            }
            if (complete) {
                circle(x, y + 48, 19, TEAL);
                icon(CHECK, x, y + 48, 30, WHITE);
            }
        }
        choices(h * .674f, 242);
    }

    private void amount() {
        float yy = h * .221f;
        panel(xm, yy, 580, 90, 45, WHITE);
        icon(g.profile.speech ? SOUND : SILENCE, xm - 243, yy, 47, BLUE);
        text("数一数，有几个", xm - 48, yy, 34, 282, INK);
        fit(car(l.target), xm + 157, yy, 135, 82, 0);
        text("？", xm + 253, yy, 41, 43, INK);
        hot("repeat", "重听题目", xm, yy, 580, 90);
        int n = l.sample.length / 2;
        float dx = min(245, (span - 135) / n);
        for (int i = 0; i < l.sample.length; i++) {
            float x = xm + (i % n - (n - 1) * .5f) * dx, y = h * .504f + (i / n - .5f) * 158;
            box(x, y, dx - 14, 149, 30, 0xF8FFFFF9);
            toy(l.sample[i], x, y, dx - 30, 127);
        }
        for (int i = 0; i < 3; i++) {
            float x = xm + (i - 1) * 226, y = h * .79f;
            String key = "answer" + i;
            pill(x, y + down(key), 187, 106, b.used[i] ? TEAL : BLUE);
            if (b.used[i])
                icon(CHECK, x + 59, y, 41, WHITE);
            text("" + l.choices[i], x, y, 58, 141, WHITE);
            if (guide == i)
                highlight(x, y, 186, 104, 52);
            hot(key, l.choices[i] + " 个", x, y, 186, 104);
        }
    }

    private void route() {
        question("走相邻的格子，拿到礼物", h * .213f, 692);
        float step = min(151, (h * .66f) / l.rows), ww = step * l.cols, hh = step * l.rows;
        float left = xm - ww / 2 + step / 2, top = h * .626f - hh / 2 + step / 2;
        panel(xm, h * .626f, ww + 24, hh + 24, 37, 0xFFFFF4CC);
        for (int i = 0; i < l.blocked.length; i++) {
            float x = left + i % l.cols * step, y = top + i / l.cols * step;
            float size = step - 6;
            if (l.blocked[i]) {
                box(x, y, size, size, 21, 0xFFA1D977);
                box(x, y + 15, 16, 49, 8, 0xFF9D6C43);
                circle(x - 13, y - 5, 26, 0xFF42A267);
                circle(x + 13, y - 8, 27, 0xFF43AC69);
                circle(x, y - 25, 24, 0xFF6FC955);
                circle(x + 8, y - 24, 7, 0xFFFFA547);
            } else {
                box(x, y, size, size, 21, 0xFFE8CA90);
                box(x, y - 4, size, size - 6, 21, i == l.end ? 0xFFFFE983 : 0xFFFFFBEC);
                if (l.neighbor(b.car, i))
                    circle(x, y, 12, 0xFF81D1BB);
                if (guide == i)
                    highlight(x, y, step - 17, step - 17, 19);
                if (i == l.end)
                    icon(GIFT, x, y, size * .75f, CORAL);
            }
            hot("cell" + i, l.blocked[i] ? "小树" : i == l.end ? "礼物" : "道路", x, y, size, size);
        }
        for (int j = 1; j <= b.steps; j++) {
            int a = b.trail[j - 1], k = b.trail[j];
            segment(left + a % l.cols * step, top + a / l.cols * step, left + k % l.cols * step,
                    top + k / l.cols * step, TEAL, 18);
        }
        float cx = left + b.car % l.cols * step, cy = top + b.car / l.cols * step;
        circle(cx, cy, step * .406f, 0xFFCEF2F3);
        fit(car(l.target), cx, cy, step * .918f, step * .832f, 0);
        if (b.red > 0 && b.wrong < l.blocked.length)
            edge(left + b.wrong % l.cols * step, top + b.wrong / l.cols * step, step - 11, step - 11, 21,
                    CORAL, 6);
        if (b.finished) {
            medal(cx, cy - 37, 47);
        }
    }

    private void pieces() {
        question("点一下转一转，拼好车车", h * .208f, 687);
        float step = min(h * .294f, (span - 338) / l.cols), ww = step * l.cols, hh = step * l.rows;
        float x = xm - 150, y = h * .618f;
        Bitmap bitmap = car(l.target);
        panel(x, y, ww + 36, hh + 36, 35, PAPER);
        for (int i = 0; i < b.angles.length; i++) {
            float px = x + (i % l.cols - (l.cols - 1) * .5f) * step, py = y + (i / l.cols - .5f) * step;
            c.save();
            float k = 1 - transition(i, b.angles[i], .166f);
            c.clipRect(px - step / 2, py - step / 2, px + step / 2, py + step / 2);
            c.rotate((b.angles[i] - k * k) * 90, px, py);
            c.clipRect(px - step / 2 + 2, py - step / 2 + 2, px + step / 2 - 2, py + step / 2 - 2);
            grad(x, y, ww, hh, 0, 0xFFAAEDFC, 0xFFFFF2BC);
            box(x, y + hh * .34f, ww, hh * .333f, 0, 0xFF9BE1B0);
            float size = min(ww * .967f, hh * 1.358f);
            fit(bitmap, x, y, size, hh * .981f, 0);
            c.restore();
            if (b.finished)
                continue;
            if (b.angles[i] != 0) {
                circle(px + step * .342f, py - step * .35f, 22, 0xEAFFFFFF);
                icon(TURN, px + step * .342f, py - step * .35f, 35, BLUE);
                hot("answer" + i, "旋转第 " + (i + 1) + " 块", px, py, step - 5, step - 5);
                if (guide == i)
                    highlight(px, py, step - 12, step - 12, 15);
            } else {
                circle(px + step * .34f, py - step * .35f, 20, TEAL);
                icon(CHECK, px + step * .34f, py - step * .35f, 32, WHITE);
            }
        }
        float ref = x + ww * .5f + 184;
        panel(ref, y, 251, 253, 30, PAPER);
        text("照着拼", ref, y - 77, 31, 207, INK);
        fit(bitmap, ref, y + 23, 229, 154, 0);
    }

    private void park() {
        question("把车送到影子一样的车位", h * .214f, 658);
        int n = l.choices.length;
        float pitch = min(328, (span - 64) / n);
        for (int i = 0; i < n; i++) {
            float x = xm + (i - (n - 1) * .5f) * pitch, y = h * .426f, yy = h * .726f, cw = pitch - 19;
            boolean filled = b.filled(i);
            panel(x, y, cw, 193, 27, filled ? 0xFFDCFAD8 : 0xFFD3EDF3);
            box(x, y - 75, cw + 5, 45, 19, filled ? TEAL : BLUE);
            for (int k = -2; k <= 2; k++) box(x + k * cw * .175f, y - 75, cw * .087f, 12, 7, 0x8EFFFFFF);
            float t = transition(i, filled ? 1 : 0, .252f);
            if (filled && t < 1) {
                float ease = 1 - (1 - t) * (1 - t);
                int index = b.index(l.sample[i]);
                float px = xm + (index - (n - 1) * .5f) * pitch;
                fit(car(l.sample[i]), px + (x - px) * ease, yy + (y + 13 - yy) * ease, cw - 25, 145, 0);
            } else
                fit(car(l.sample[i]), x, y + 13, cw - 25, 135, filled ? 0 : 1);
            if (b.chosen >= 0 && guide == i)
                highlight(x, y, cw, 193, 25);
            if (!filled)
                hot("bay" + i, "第 " + (i + 1) + " 个车位", x, y, cw, 192);
            if (b.used[i])
                edge(x, yy, cw, 182, 23, 0xA4FFFFFF, 5);
            else {
                panel(x, yy, cw, 182, 27, i == b.chosen ? 0xFFFFEEAA : 0xFFFFFEF6);
                if (i != g.drag)
                    toy(l.choices[i], x, yy, cw - 12, 158);
                if (b.chosen == i || b.chosen < 0 && guide == i)
                    highlight(x, yy, cw, 182, 27);
                hot("answer" + i, g.fleet[l.choices[i]].name, x, yy, cw, 181);
            }
        }
    }

    /** 图形驱动异常时，用同一套世界距离、车道、星星和判定绘制透视路线。 */
    private void cardRoute(Drive d) {
        String scenery = switch (d.terrain) {
            case Fleet.SEA -> "port";
            case Fleet.SKY -> "airport";
            case Fleet.RAIL -> "rail";
            default -> "meadow";
        };
        bg(scenery);
        float horizon = h * .328f, player = h * .728f;
        float pitch = min(h * .281f, span * .207f);
        float far = .159f, near = (h - horizon) / (player - horizon);
        float edge = pitch * 1.55f;
        float topRoad = horizon + (player - horizon) * far;
        int surface = switch (d.terrain) {
            case Fleet.SEA -> 0xB320ACE8;
            case Fleet.SKY -> 0xC593E7F3;
            case Fleet.RAIL -> 0xEFBB9066;
            default -> 0xFA54748A;
        };
        poly(surface, xm - edge * far, topRoad, xm + edge * far, topRoad, xm + edge * near, h,
                xm - edge * near, h);
        for (int dir : new int[] {-1, 1}) {
            segment(xm + dir * edge * far, topRoad, xm + dir * edge * near, h, 0xF5FFFFEC, 9);
            if (d.terrain == Fleet.RAIL)
                for (int i = -1; i <= 1; i++) {
                    float x = pitch * (i + dir * .218f);
                    segment(xm + x * far, topRoad, xm + x * near, h, 0xEF50575F, 7);
                }
            for (int i = 0; i < 16; i++) {
                float z = i * 5 - d.distance % 5;
                float a = 18 / (18 + z), b = 18 / (20 + z);
                segment(xm + dir * a * pitch * .5f, horizon + (player - horizon) * a,
                        xm + dir * b * pitch * .5f, horizon + (player - horizon) * b, 0xEFFFFFFF, 11 * a);
            }
        }
        for (int i = 3; i >= 0; i--) {
            float t = 18 / (18 + d.next + i * Drive.GAP);
            float x = xm + d.lanes[i] * pitch * t, y = horizon + (player - horizon) * t;
            oval(x, y, 71 * t, 20 * t, 0x45185764);
            medal(x, y - 54 * t, max(15, 52 * t));
        }
        toy(d.vehicle, xm + d.x * pitch, player, pitch * 1.05f, pitch * .77f);
    }

    private void driving() {
        Drive d = g.drive;
        if (g.useCards())
            cardRoute(d);
        else if (!g.stageReady()) {
            bg("garage");
            toy(d.vehicle, xm, ym, w * .43f, h * .39f);
        }
        float cy = top + button * .5f;
        round("back", "离开驾驶", left + button * .5f, cy, button, BACK, SEA);
        round("pause", "暂停", right - button * .5f, cy, button, PAUSE, SEA);
        String points = d.goal > 0 ? d.hits + " / " + d.goal : "" + d.hits;
        badge(xm, cy, 226, 78, points, STAR);
        if (d.goal == 0) {
            round("switchCar", "换一辆车", left + button * 1.67f, cy, button * .875f, GRID, SEA);
            box(xm, cy + 71, 246, 43, 22, 0xB61D6275);
            text("最好  " + max(d.hits, g.profile.record), xm, cy + 71, 27, 212, WHITE);
        }
        float r = 127, by = bottom - r * .66f;
        round("left", "向左", left + 87, by, r, BACK, BLUE);
        round("right", "向右", right - 87, by, r, NEXT, BLUE);
        round("boost", d.fast ? "恢复车速" : "加速", right - 87, by - 145, 94, d.fast ? MINUS : FAST,
                d.fast ? CORAL : TEAL);
        if (d.ready > 0) {
            float n = g.profile.slow ? 0 : (float) sin(d.ready * 4) * 4;
            title("准备出发", xm, h * .39f, 68 + n, 568);
        } else if (d.clock < 5) {
            box(xm, bottom - 32, 388, 57, 32, 0xDB1A4159);
            text("点左右两边换道，收集星星", xm, bottom - 32, 26, 353, WHITE);
        } else if (d.streak >= 3) {
            title("连收 " + d.streak + " 颗", xm, bottom - 34, 36, 340);
        }
        if (d.glint > 0 && !g.profile.slow) {
            float a = 1 - d.glint / .56f;
            float sx = xm + d.x * h * .291f, sy = h * .722f;
            for (int i = 0; i < 9; i++) {
                float angle = i * .6981f;
                float r1 = 64 + 145 * a;
                star(sx + (float) cos(angle) * r1, sy + (float) sin(angle) * r1 - a * 62, 15 * (1 - a) + 3,
                        alpha(GOLD, (int) (255 * (1 - a))));
            }
        }
    }
}
