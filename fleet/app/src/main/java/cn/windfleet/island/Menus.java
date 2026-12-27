package cn.windfleet.island;

import static cn.windfleet.island.Game.*;
import static cn.windfleet.island.Level.*;
import static java.lang.Math.*;

import android.graphics.*;
import java.math.BigInteger;

/** 首页、岛屿航线、展馆和进度册。所有入口均使用独立图标，支持不识字的儿童选取。 */
class Menus extends Art {
    Menus(Game g) {
        super(g);
    }

    private float wave(float offset) {
        return g.profile.slow ? 0 : (float) sin(g.time * 2.16 + offset);
    }

    void home() {
        Bitmap b = get("scenes/home");
        // 超宽屏以车窗为锚点裁切；在 4:3 平板上保留标题左边的天空。
        float target = max(h, w / 1.92f);
        float tw = max(w, h * 1.50f);
        float x = (w - tw) * .425f, y = (h - target) * .31f;
        rect.set(x, y, x + tw, y + target);
        c.drawBitmap(b, null, rect, bitmapPaint);
        grad(xm, h - 111, w, 234, 0, 0x0024476C, 0x85415265);
        float cy = top + button * .47f;
        badge(left + 85, cy, 170, button * .8f, g.profile.score + "", STAR);
        hot("score", "我的贴纸", left + 85, cy, 170, button);
        round("voice", "切换讲解", right - button * 1.72f, cy, button * .91f,
                g.profile.speech ? SOUND : SILENCE, SEA);
        round("settings", "设置", right - button * .47f, cy, button * .91f, GEAR, SEA);
        float logo = min(min(w * .383f, h * .566f), span * .407f);
        float cx = max(left + logo * .5f + 5, w * .228f);
        sprite("logo", cx, h * .328f + wave(0) * 4, logo);
        float btnW = min(431, span * .347f), btnH = g.compact ? 111 : 108;
        String label = g.profile.pending.isEmpty()
                ? (g.profile.frontier.equals(BigInteger.ONE) ? "开始冒险" : "海岛冒险")
                : "继续游戏";
        float by = h * .68f;
        float dy = down("adventure");
        box(cx, by + dy + 11, btnW + 10, btnH + 11, 78, 0x60366264);
        box(cx, by + dy + 5, btnW + 9, btnH + 7, 78, WHITE);
        pill(cx, by + dy, btnW, btnH, 0xFFFF9126);
        icon(PLAY, cx - btnW * .331f, by + dy, 60, WHITE);
        text(label, cx + btnW * .073f, by + dy + 3, 49, btnW * .646f, 0xFFA65322);
        text(label, cx + btnW * .073f, by + dy - 1, 49, btnW * .646f, WHITE);
        hot("adventure", label, cx, by, btnW, btnH);
        String[] names = {"车车展馆", "游乐场", "去兜风", "贴纸册"};
        String[] keys = {"show", "play", "tour", "album"};
        int[] colors = {0xFFFFB52C, 0xFFFA8267, 0xFF1CC3AC, 0xFFA77BE1};
        float pitch = min(353, (span - 9) / 4), bw = pitch - 24, bh = 93;
        for (int i = 0; i < 4; i++) {
            float px = xm + (i - 1.5f) * pitch + 7, py = bottom - 59 + down(keys[i]);
            float ic = min(143, pitch * .458f);
            float rw = bw - ic * .19f, tx = px + ic * .079f;
            box(tx, py + 9, rw, bh + 3, 51, alpha(INK, 113));
            box(tx, py + 5, rw, bh, 51, colors[i]);
            grad(tx, py - 2, rw, bh - 3, 51, WHITE, tint(PAPER, colors[i], .092f));
            edge(tx, py - 2, rw - 4, bh - 5, 51, WHITE, 4);
            text(names[i], px + ic * .38f, py - 2, 37, pitch - ic - 40, INK);
            float offset = i == 2 ? -6 : 0;
            quadrant("icons", i, px - pitch * .30f, py - 11 + offset + wave(i * 2) * 3, ic);
            hot(keys[i], names[i], px, py, bw + 9, bh + 17);
        }
    }

    void cards(boolean play) {
        int page = play ? g.arcadePage : g.categoryPage;
        bg(play ? "meadow" : "station");
        header(play ? "游乐场" : "选一支车队", false);
        float area = min(1250, span - button * 2 - 42), pitch = area / 3;
        float minY = top + button + 37, maxY = bottom - 69, ph = (maxY - minY) * .5f;
        for (int i = 0; i < 6; i++) {
            int id = page * 6 + i;
            String key = (play ? "game" : "group") + id;
            float x = xm + (i % 3 - 1) * pitch, y = minY + ph * (i / 3 + .5f) + down(key), cw = pitch - 24,
                  ch = ph - 25;
            int col = COLORS[id];
            panel(x, y, cw, ch, 39, 0xFFFFFBEF);
            float iw = min(cw * .754f, ch * .722f);
            if (play) {
                oval(x, y - 28, iw * 1.251f, iw * .876f, alpha(col, 28));
                gameIcon(id, x, y - 31 + wave(id) * 2, iw);
            } else
                toy(Fleet.FEATURED[id], x, y - 32, cw * .83f, ch * .632f);
            String label = play ? TITLES[id] : Fleet.GROUPS[id];
            float chip = min(cw * .807f, 231);
            box(x, y + ch * .323f, chip, 55, 30, alpha(col, 34));
            text(label, x, y + ch * .323f, 34, chip - 18, INK);
            hot(key, label, x, y, cw, ch);
        }
        sidePages(page, 2);
    }

    private void sidePages(int page, int count) {
        round("prev", "上一页", left + button / 2, ym, button, BACK, SEA);
        round("next", "下一页", right - button / 2, ym, button, NEXT, SEA);
        pages(page, count, bottom - 23);
    }

    void album() {
        bg("meadow");
        header(Fleet.GROUPS[g.albumPage] + "贴纸", false);
        float area = min(1250, span - button * 2 - 28), pitch = area / 4;
        float minY = top + button + 25, ph = (bottom - 90 - minY) * .5f;
        for (int i = 0; i < 8; i++) {
            int id = g.albumPage * 8 + i;
            String key = "sticker" + id;
            float x = xm + (i % 4 - 1.5f) * pitch, y = minY + ph * (i / 4 + .5f) + down(key),
                  cw = pitch - 17, ch = ph - 21;
            boolean owned = g.profile.stickers[id];
            panel(x, y, cw, ch, 29, owned ? 0xFFFFF6D7 : 0xFFF3FCFC);
            if (owned) {
                toy(id, x, y - 19, cw * .91f, ch * .642f);
                medal(x + cw * .37f, y - ch * .356f, 23);
            } else {
                fit(car(id), x, y - 20, cw * .863f, ch * .606f, 2);
                icon(LOCK, x, y - 15, 48, 0xFF658BA3);
            }
            text(g.fleet[id].name, x, y + ch * .326f, 30, cw - 17, owned ? INK : MUTED);
            hot(key, g.fleet[id].name, x, y, cw, ch);
        }
        round("prev", "上一组", left + button / 2, ym, button, BACK, SEA);
        round("next", "下一组", right - button / 2, ym, button, NEXT, SEA);
        badge(xm - 172, bottom - 34, 196, 66, g.profile.stickerCount + " / 96", STAR);
        box(xm + 119, bottom - 34, 381, 55, 28, 0xBA18515B);
        text("闯关或练习，收集新贴纸", xm + 119, bottom - 34, 28, 365, WHITE);
    }

    void gallery() {
        if (!g.stageReady()) {
            bg(Fleet.SCENES[Fleet.scene(g.vehicle)]);
            toy(g.vehicle, xm, h * .406f, w * .55f, h * .414f);
        }
        int id = g.vehicle, group = id / 8;
        Fleet f = g.fleet[id];
        float cy = top + button / 2;
        round("back", "返回", left + button / 2, cy, button, BACK, SEA);
        round("settings", "设置", right - button / 2, cy, button, GEAR, SEA);
        int swatch = g.profile.paints[id];
        if (!g.useCards()) {
            float paletteX = left + button + 115;
            panel(paletteX, cy, 192, 74, 37, g.painting ? 0xFFFFEA96 : PAPER);
            int selected = swatch == 0 ? f.paint | 0xFF000000 : Fleet.PAINTS[swatch] | 0xFF000000;
            circle(paletteX - 55, cy, 24, selected);
            ring(paletteX - 55, cy, 24, 2, 0x33215463);
            oval(paletteX - 62, cy - 9, 12, 7, 0xC3FFFFFF);
            text(g.painting ? Fleet.COLORS[swatch] : "换颜色", paletteX + 28, cy, 28, 109, INK);
            hot("paints", "换颜色", paletteX, cy, 191, 76);
        }
        float head = min(524, span - button * 2 - 311);
        float ty = top + 37;
        float nameSize = min(50, (head - 104) / f.name.length());
        float tx = xm - 32;
        text(f.pinyin, tx, ty - 14, 24, head - 82, INK);
        title(f.name, tx, ty + 30, nameSize, head - 91);
        round("say", "听车名", tx + min(head * .5f, nameSize * f.name.length() * .5f + 65), cy + 5, 74,
                g.profile.speech ? SOUND : SILENCE, BLUE);
        float ay = h * .422f;
        round("prevVehicle", "上一辆", left + button * .71f, ay, button * 1.042f, BACK, SEA);
        round("nextVehicle", "下一辆", right - button * .71f, ay, button * 1.042f, NEXT, SEA);
        if (!g.touchedModel && g.elapsed < 7) {
            float hintX = left + 137;
            box(hintX, h * .606f, 266, 50, 25, 0xA330505D);
            icon(TURN, hintX - 98, h * .606f, 37, WHITE);
            text(g.useCards() ? "点车听介绍" : "滑动看全景", hintX + 17, h * .606f, 26, 194, WHITE);
        }
        float shelfY = bottom - 65, sy = shelfY - 133, sw = min(span, 1436);
        float actions = min(244, sw * .193f);
        button("action", g.useCards() ? "听介绍" : "动一动", xm - sw / 2 + actions / 2, sy, actions, 85,
                BLUE, TURN);
        button("startDrive", "去兜风", xm + sw / 2 - actions / 2, sy, actions, 85, TEAL, WHEEL);
        float descW = sw - actions * 2 - 35;
        panel(xm, sy, descW, 82, 41, PAPER);
        icon(g.profile.speech ? SOUND : SILENCE, xm - descW / 2 + 43, sy, 46, BLUE);
        text(f.purpose, xm + 22, sy, 31, descW - 108, INK);
        hot("about", "听用途", xm, sy, descW, 80);
        float tabW = min(182, sw * .144f), item = (sw - tabW - 16) / 8;
        float tx0 = xm - sw * .5f;
        panel(xm, shelfY, sw, 129, 34, 0xFFF0F9F7);
        if (g.painting && !g.useCards()) {
            float doneW = min(sw * .166f, 191);
            float pitch = (sw - doneW - 32) / Fleet.PAINTS.length;
            for (int i = 0; i < Fleet.PAINTS.length; i++) {
                float x = tx0 + 14 + pitch * (i + .5f);
                float radius = min(42, pitch * .389f);
                int ink = 0xFF000000 | (i == 0 ? f.paint : Fleet.PAINTS[i]);
                circle(x, shelfY + 5, radius + 3, tint(ink, INK, .29f));
                circle(x, shelfY, radius, ink);
                ring(x, shelfY, radius, 4, WHITE);
                oval(x - radius * .32f, shelfY - radius * .44f, radius * .57f, radius * .29f, 0x99FFFFFF);
                if (i == 0)
                    text("原色", x, shelfY + 3, 24, radius * 1.7f, INK);
                if (i == swatch) {
                    ring(x, shelfY, radius + 6, 4, INK);
                    if (i != 0)
                        icon(CHECK, x, shelfY, radius * 1.21f, WHITE);
                }
                hot("color" + i, Fleet.COLORS[i], x, shelfY, pitch - 4, 101);
            }
            button("paintDone", "完成", xm + sw / 2 - doneW * .5f - 8, shelfY, doneW - 12, 81, TEAL, CHECK);
            return;
        }
        float menuX = tx0 + tabW / 2 + 7;
        grad(menuX, shelfY, tabW - 8, 106, 23, 0xFF45C5ED, 0xFF1997D8);
        icon(GRID, menuX, shelfY - 20, 43, WHITE);
        text(Fleet.GROUPS[group], menuX, shelfY + 24, 27, tabW - 18, WHITE);
        hot("groups", "选择车队", menuX, shelfY, tabW - 6, 104);
        for (int i = 0; i < 8; i++) {
            int vid = group * 8 + i;
            float x = tx0 + tabW + 9 + (i + .5f) * item;
            int accent = vid == id ? 0xFFFFBE45 : WHITE;
            box(x, shelfY, item - 7, 105, 21, vid == id ? 0xFFFFEDAD : WHITE);
            if (vid == id)
                edge(x, shelfY, item - 9, 104, 21, accent, 5);
            fit(car(vid), x, shelfY, item - 16, 92, 0);
            if (g.profile.paints[vid] != 0) {
                circle(x + item * .31f, shelfY - 32, 14, WHITE);
                circle(x + item * .31f, shelfY - 32, 11, 0xFF000000 | Fleet.PAINTS[g.profile.paints[vid]]);
            }
            hot("car" + vid, g.fleet[vid].name, x, shelfY, item - 4, 110);
        }
    }

    void map() {
        bg("island");
        BigInteger start = g.chart.multiply(SIX).add(BigInteger.ONE);
        BigInteger frontier = g.profile.frontier;
        header("第 " + shortNum(g.chart.add(BigInteger.ONE)) + " 座岛", false);
        float d = min(405, span * .291f);
        float y1 = h * .283f, y2 = h * .612f;
        float[] xx = {xm - d, xm, xm + d, xm + d, xm, xm - d};
        float[] yy = {y1 + 8, y1 - 10, y1 + 8, y2 - 5, y2 + 8, y2 - 5};
        line.reset();
        line.moveTo(xx[0], yy[0]);
        for (int i = 1; i <= 5; i++) {
            if (i == 3)
                line.cubicTo(xx[2] + d * .61f, yy[2], xx[3] + d * .61f, yy[3], xx[3], yy[3]);
            else
                line.cubicTo(xx[i - 1] + (xx[i] - xx[i - 1]) * .42f, yy[i - 1] + (i % 2 == 0 ? 49 : -47),
                        xx[i] - (xx[i] - xx[i - 1]) * .42f, yy[i] + (i % 2 == 0 ? 42 : -43), xx[i], yy[i]);
        }
        stroke(0x96689436, 69);
        c.drawPath(line, p);
        stroke(0xFFE3A654, 63);
        c.drawPath(line, p);
        stroke(0xFFFFD587, 56);
        c.drawPath(line, p);
        stroke(0xFFFFF5C4, 6);
        p.setPathEffect(new DashPathEffect(new float[] {16, 20}, 0));
        c.drawPath(line, p);
        p.setPathEffect(null);
        for (int i = 0; i < 6; i++) {
            BigInteger n = start.add(BigInteger.valueOf(i));
            int mode = modeFor(n), state = n.compareTo(frontier);
            boolean active = state == 0;
            float x = xx[i], y = yy[i] + down("node" + i);
            int color = state > 0 ? 0xFF569697 : COLORS[mode];
            if (active) {
                circle(x, y, 91 + wave(0) * 3, 0x8FFFFFFF);
                ring(x, y, 88 + wave(0) * 3, 5, 0xFFFFDA3F);
            }
            circle(x, y + 6, 74, tint(color, INK, .3f));
            circle(x, y, 74, WHITE);
            circle(x, y, 68, color);
            circle(x, y, 60, state > 0 ? 0xFFEAF6F1 : 0xFFFFF6D5);
            gameIcon(mode, x, y - (active ? 4 + wave(1) * 4 : 0), active ? 119 : 102);
            circle(x - 54, y - 52, 28, WHITE);
            circle(x - 54, y - 52, 24, color);
            String value = shortNum(n);
            if (value.length() > 4)
                value = String.valueOf(i + 1);
            text(value, x - 54, y - 52, 25, 42, WHITE);
            if (state > 0) {
                circle(x + 51, y + 41, 22, WHITE);
                icon(LOCK, x + 51, y + 41, 36, SEA);
            }
            if (state < 0)
                medal(x + 52, y + 42, 26);
            panel(x, y + 96, 181, 50, 26, active ? 0xFFFFEA92 : WHITE);
            text(TITLES[mode], x, y + 96, 29, 160, INK);
            hot("node" + i, TITLES[mode], x, y + 22, 184, 212);
        }
        float bottomY = bottom - 49;
        boolean live = frontier.compareTo(start.add(SIX)) < 0;
        if (g.chart.signum() > 0)
            round("prev", "上一座岛", xm - 292, bottomY, 82, BACK, SEA);
        if (!live)
            round("next", "下一座岛", xm + 292, bottomY, 82, NEXT, SEA);
        String label = live ? "第 " + shortNum(frontier) + " 关  出发" : "回到当前关";
        button("current", label, xm, bottomY, 390, 92, TEAL, PLAY);
    }

    void story() {
        Level l = g.board.level;
        if (g.storyStep >= 0) {
            demonstration(l);
            return;
        }
        bg("meadow");
        header(STORIES[l.story], true);
        float ww = min(986, span - (l.practice ? button * 2 + 31 : 125)), yy = h * .493f;
        if (l.practice) {
            round("prev", "上一个任务", left + button / 2, yy, button, BACK, SEA);
            round("next", "下一个任务", right - button / 2, yy, button, NEXT, SEA);
            badge(left + button + 103, top + button / 2, 175, 63, (l.story + 1) + " / 12", FLAG);
        }
        panel(xm, yy, ww, 459, 47, PAPER);
        text("点点车车，看它怎么帮忙", xm, yy - 174, 37, ww - 48, INK);
        float width = (ww - 65) / l.sample.length;
        for (int i = 0; i < l.sample.length; i++) {
            int id = l.sample[i];
            float x = xm + (i - (l.sample.length - 1) * .5f) * width;
            box(x, yy - 34, width - 15, 193, 25, tint(WHITE, COLORS[id % 12], .124f));
            fit(car(id), x, yy - 52, width - 31, 126, 0);
            text(g.fleet[id].name, x, yy + 28, 27, width - 26, INK);
            hot("peek" + id, g.fleet[id].name, x, yy - 34, width - 17, 188);
        }
        text(g.phrases.get("story" + l.story), xm, yy + 139, 34, ww - 71, INK);
        float pitch = min(306, span / 3);
        button("repeat", "再听一次", xm - pitch, bottom - 61, pitch - 25, 92, BLUE, SOUND);
        button("watch", "看演示", xm, bottom - 61, pitch - 25, 92, 0xFFFF9228, PLAY);
        button("begin", "去选车", xm + pitch, bottom - 61, pitch - 25, 92, TEAL, NEXT);
    }

    /** 任务内的立体讲解。点任意缩略图可回看，右侧按钮可直接开始答题。 */
    private void demonstration(Level l) {
        int step = g.storyStep, id = l.sample[step], count = l.sample.length;
        Fleet car = g.fleet[id];
        if (!g.stageReady()) {
            bg(Fleet.SCENES[Fleet.scene(id)]);
            toy(id, xm, h * .391f, span * .57f, h * .418f);
        }
        float cy = top + button / 2;
        header(car.name, true);
        badge(left + button + 107, cy, 182, 68, (step + 1) + " / " + count, FLAG);
        round("prev", "上一个伙伴", left + button * .71f, h * .397f, button, BACK, SEA);
        round("next", "下一个伙伴", right - button * .71f, h * .397f, button, NEXT, SEA);
        float sy = bottom - 198, desc = min(800, span * .84f);
        panel(xm, sy, desc, 82, 41, PAPER);
        icon(g.profile.speech ? SOUND : SILENCE, xm - desc / 2 + 52, sy, 48, BLUE);
        text(car.purpose, xm + 25, sy, 34, desc - 135, INK);
        hot("repeat", "再听一次" + car.name + "的用途", xm, sy, desc, 82);
        float shelf = bottom - 67, sw = min(1190, span), go = min(256, sw * .256f);
        float pitch = (sw - go - 26) / count;
        for (int i = 0; i < count; i++) {
            float x = xm - sw / 2 + pitch * (i + .5f);
            int vid = l.sample[i];
            float width = pitch - 12;
            panel(x, shelf, width, 110, 28, i == step ? 0xFFFFF0AC : PAPER);
            if (i == step)
                edge(x, shelf, width - 5, 108, 27, 0xFFFFAE2A, 6);
            fit(car(vid), x, shelf, width - 24, 93, 0);
            circle(x - width / 2 + 25, shelf - 30, 21, i == step ? 0xFFFF9325 : SEA);
            text("" + (i + 1), x - width / 2 + 25, shelf - 30, 25, 32, WHITE);
            hot("peek" + vid, "演示" + g.fleet[vid].name, x, shelf, width, 110);
        }
        button("begin", "去选车", xm + sw / 2 - go / 2, shelf, go, 97, TEAL, NEXT);
    }

    void overlay() {
        c.drawColor(0x85213955);
        g.hits.clear();
        float width = min(820, span - 64);
        if (g.overlay == SETTINGS) {
            float hh = min(652, h - 70);
            panel(xm, ym, width, hh, 53, PAPER);
            title("游戏设置", xm, ym - hh / 2 + 75, 51, 370);
            round("close", "关闭设置", xm + width * .5f - 62, ym - hh / 2 + 61, 80, CLOSE, SEA);
            String[] labels = {"中文讲解", "游戏音效", "减少动效"};
            String[] keys = {"speech", "effects", "slow"};
            boolean[] states = {g.profile.speech, g.profile.effects, g.profile.slow};
            for (int i = 0; i < 3; i++) {
                float y = ym - 147 + i * 103;
                boolean enabled = states[i];
                box(xm, y, width - 88, 90, 27, 0xFFEDF4EF);
                text(labels[i], xm - width * .5f + 182, y, 35, 226, INK);
                float x = xm + width * .5f - 156;
                box(x, y, 138, 64, 32, enabled ? TEAL : 0xFFA2B5BF);
                circle(x + (enabled ? 36 : -36), y, 26, WHITE);
                text(enabled ? "开" : "关", x + (enabled ? -22 : 22), y, 27, 46, WHITE);
                hot(keys[i], labels[i] + (enabled ? "已开" : "已关"), xm, y, width - 88, 90);
            }
            float pitch = (width - 79) / 3;
            String[] names = {"轻松", "成长", "挑战"};
            text("难度会从下一局开始生效", xm, ym + 157, 29, width - 110, MUTED);
            for (int i = 0; i < 3; i++) {
                float x = xm + (i - 1) * pitch, y = ym + 241;
                boolean s = g.profile.difficulty == i;
                if (s)
                    button("tier" + i, names[i], x, y, pitch - 21, 84, TEAL, CHECK);
                else {
                    panel(x, y, pitch - 21, 84, 38, WHITE);
                    text(names[i], x, y, 33, pitch - 32, INK);
                    hot("tier" + i, names[i], x, y, pitch - 21, 84);
                }
            }
        } else {
            float ww = min(711, span - 110);
            panel(xm, ym, ww, 481, 50, PAPER);
            title("休息一下", xm, ym - 162, 50, 450);
            button("continue", "继续玩", xm, ym - 39, ww - 196, 99, TEAL, PLAY);
            float pitch = (ww - 55) / 3;
            String[] names = {"回首页", "重新玩", "设置"};
            String[] keys = {"quit", "restart", "settings"};
            int[] symbols = {HOME, REPEAT, GEAR};
            for (int i = 0; i < 3; i++) {
                float x = xm + (i - 1) * pitch, y = ym + 114;
                box(x, y, pitch - 17, 142, 31, 0xFFE5F3F2);
                icon(symbols[i], x, y - 23, 57, SEA);
                text(names[i], x, y + 34, 30, pitch - 24, INK);
                hot(keys[i], names[i], x, y, pitch - 17, 142);
            }
        }
    }

    void victory() {
        bg("meadow");
        float ww = min(895, span - 125), cy = h * .49f;
        panel(xm, cy, ww, 529, 55, PAPER);
        title(g.fresh >= 0 ? "新贴纸到啦" : "任务完成啦", xm, cy - 188, 57, ww - 87);
        float iconSize = min(ww * .339f, 289);
        sprite("cheer", xm - ww * .233f, cy + 8 + wave(1) * 4, iconSize);
        int id = g.fresh >= 0 ? g.fresh : g.lastPrize;
        float x = xm + ww * .203f;
        float sw = ww * .407f;
        c.save();
        c.rotate(4, x, cy);
        panel(x, cy + 8, sw, 257, 34, 0xFFFFE9A3);
        fit(car(id), x, cy - 14, sw * .882f, 162, 0);
        text(g.fleet[id].name, x, cy + 91, 33, sw - 24, INK);
        c.restore();
        for (int j = -1; j <= 1; j++) medal(xm + j * 86, cy + 195 + abs(j) * 7, 43 - abs(j) * 6);
        float by = bottom - 49;
        button("again", "再玩一次", xm - 184, by, 303, 94, BLUE, REPEAT);
        button("advance", g.board.level.practice ? "再来一局" : "下一关", xm + 179, by, 319, 94, TEAL,
                NEXT);
        round("back", "返回", left + button / 2, top + button / 2, button, BACK, SEA);
        badge(right - 100, top + button / 2, 204, 69, g.profile.stickerCount + " / 96", STAR);
        confetti(g.elapsed);
    }

    void confetti(float time) {
        if (time > 3 || g.profile.slow)
            return;
        for (int i = 0; i < 62; i++) {
            float x = (float) (w * ((i * .618) % 1) + sin(time * 4 + i) * 46);
            float y = time * (240 + i % 6 * 39) - 240 * (i % 11) / 10f;
            c.save();
            c.rotate(time * 211 + i * 21, x, y);
            box(x, y, 10, 23, 3, COLORS[i % 12]);
            c.restore();
        }
    }
}
