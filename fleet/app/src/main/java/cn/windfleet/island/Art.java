package cn.windfleet.island;

import static java.lang.Math.*;

import android.content.Context;
import android.content.res.AssetManager;
import android.graphics.*;
import android.util.LruCache;
import java.io.*;
import java.math.BigInteger;

/** 界面以可见区域的中心和边长定位。一次布局同时产出触控区域，避免缩放后点击偏移。 */
class Art {
    static final int INK = 0xFF164365, MUTED = 0xFF52738C, PAPER = 0xFFFFF9E8, WHITE = 0xFFFFFFFF,
                     TEAL = 0xFF13B597, SEA = 0xFF147FB2, BLUE = 0xFF168FD7, CORAL = 0xFFFA7353,
                     SUN = 0xFFFFB324, GOLD = 0xFFFFD443, PLUM = 0xFF9561D9, GREEN = 0xFF6AB932,
                     PALE = 0xFFE8F4F7;
    static final int[] COLORS = {0xFFF79224, 0xFF5F8AE8, 0xFF16B194, 0xFFEF6572, 0xFF3A9FDB, 0xFFEF8A3C,
            0xFF9C74DB, 0xFF438BDE, 0xFF4CBA8A, 0xFFFF9A1B, 0xFF9D68D5, 0xFF18A3C7};
    static final int BACK = 1, NEXT = 2, CLOSE = 3, CHECK = 4, PLAY = 5, PAUSE = 6, GEAR = 7, SOUND = 8,
                     SILENCE = 9, HOME = 10, REPEAT = 11, TURN = 12, GRID = 13, STAR = 14, HINT = 15,
                     LOCK = 16, FLAG = 17, WHEEL = 18, PLUS = 19, MINUS = 20, RETURN = 21, FAST = 22,
                     GIFT = 23, PIN = 24;
    final Game g;
    final Paint p = new Paint();
    final RectF rect = new RectF(), source = new RectF();
    final Rect src = new Rect();
    final Path line = new Path();
    final Paint bitmapPaint =
            new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG | Paint.DITHER_FLAG);
    private final Paint.FontMetrics metrics = new Paint.FontMetrics();
    private final PorterDuffColorFilter shadowTint =
            new PorterDuffColorFilter(0xFF244161, PorterDuff.Mode.SRC_IN);
    private final PorterDuffColorFilter faded =
            new PorterDuffColorFilter(0xFFC3D9DE, PorterDuff.Mode.SRC_IN);
    Canvas c;
    float w, h, xm, ym, left, right, top, bottom, span, button;
    final Typeface font;
    private final AssetManager assets;
    private final LruCache<String, Bitmap> pictures;
    // Android 7 及更早的设备把位图像素计入 Java 堆。48 MB 机型需给网格、纹理和窗口留出空间。
    private static final long HEAP_MB = Runtime.getRuntime().maxMemory() >> 20;
    private static final int CACHE_KB = (int) min(36, HEAP_MB / 4) * 1024;

    static Bitmap decode(InputStream data) {
        BitmapFactory.Options opts = new BitmapFactory.Options();
        if (HEAP_MB <= 64)
            opts.inSampleSize = 2;
        return BitmapFactory.decodeStream(data, null, opts);
    }

    Art(Game game) {
        g = game;
        assets = g.getContext().getAssets();
        font = Typeface.createFromAsset(assets, "fonts/fleet.ttf");
        pictures = new LruCache<>(CACHE_KB) {
            @Override
            protected int sizeOf(String key, Bitmap value) {
                return value.getAllocationByteCount() / 1024;
            }
        };
    }

    void layout(Canvas canvas) {
        c = canvas;
        w = g.w;
        h = g.h;
        xm = w / 2;
        ym = h / 2;
        left = g.safeL + 29;
        right = w - g.safeR - 29;
        top = g.safeT + 25;
        bottom = h - g.safeB - 25;
        span = right - left;
        button = g.compact ? 96 : 84;
    }

    Bitmap get(String key) {
        Bitmap b = pictures.get(key);
        if (b != null)
            return b;
        try (InputStream stream = assets.open(key + ".webp")) {
            b = decode(stream);
            if (b == null)
                throw new IOException("格式无效");
            pictures.put(key, b);
            return b;
        } catch (IOException e) {
            throw new IllegalStateException("无法载入 " + key, e);
        }
    }

    void clear() {
        pictures.evictAll();
    }

    Bitmap car(int id) {
        return get("vehicles/" + id);
    }

    void bg(String which) {
        Bitmap b = get("scenes/" + which);
        rect.set(0, 0, w, h);
        c.drawBitmap(b, null, rect, bitmapPaint);
    }

    void sprite(String which, float x, float y, float size) {
        fit(get("scenes/" + which), x, y, size, size, 0);
    }

    void fit(Bitmap b, float x, float y, float width, float height, int style) {
        float a = min(width / b.getWidth(), height / b.getHeight());
        float dw = b.getWidth() * a * .5f, dh = b.getHeight() * a * .5f;
        rect.set(x - dw, y - dh, x + dw, y + dh);
        bitmapPaint.setColorFilter(style == 1 ? shadowTint : style == 2 ? faded : null);
        c.drawBitmap(b, null, rect, bitmapPaint);
        bitmapPaint.setColorFilter(null);
    }

    void quadrant(String which, int index, float x, float y, float size) {
        Bitmap b = get("scenes/" + which);
        int sx = (index % 2) * b.getWidth() / 2, sy = (index / 2) * b.getHeight() / 2;
        src.set(sx, sy, sx + b.getWidth() / 2, sy + b.getHeight() / 2);
        rect.set(x - size * .5f, y - size * .5f, x + size * .5f, y + size * .5f);
        c.drawBitmap(b, src, rect, bitmapPaint);
    }

    void gameIcon(int mode, float x, float y, float size) {
        quadrant("games" + mode / 4, mode % 4, x, y, size);
    }

    void toy(int id, float x, float y, float width, float height) {
        Bitmap b = car(id);
        float bw = min(width, height * 1.468f);
        oval(x, y + bw * .256f, bw * .72f, bw * .074f, 0x14204459);
        fit(b, x, y, width, height, 0);
    }

    static int alpha(int color, int alpha) {
        return color & 0xFFFFFF | alpha << 24;
    }

    static int tint(int from, int to, float t) {
        return Color.rgb((int) (Color.red(from) + (Color.red(to) - Color.red(from)) * t),
                (int) (Color.green(from) + (Color.green(to) - Color.green(from)) * t),
                (int) (Color.blue(from) + (Color.blue(to) - Color.blue(from)) * t));
    }

    static String shortNum(BigInteger n) {
        String s = n.toString();
        return s.length() <= 8 ? s : "…" + s.substring(s.length() - 6);
    }

    void brush(int color) {
        p.setAntiAlias(true);
        p.setShader(null);
        p.setStyle(Paint.Style.FILL);
        p.setStrokeJoin(Paint.Join.ROUND);
        p.setStrokeCap(Paint.Cap.ROUND);
        p.setColor(color);
    }

    void stroke(int ink, float width) {
        brush(ink);
        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(width);
    }

    void box(float x, float y, float w, float h, float r, int color) {
        brush(color);
        c.drawRoundRect(x - w / 2, y - h / 2, x + w / 2, y + h / 2, r, r, p);
    }

    void edge(float x, float y, float w, float h, float r, int color, float width) {
        stroke(color, width);
        c.drawRoundRect(x - w / 2, y - h / 2, x + w / 2, y + h / 2, r, r, p);
    }

    void grad(float x, float y, float w, float h, float r, int a, int b) {
        brush(WHITE);
        p.setShader(new LinearGradient(x, y - h * .5f, x, y + h * .54f, a, b, Shader.TileMode.CLAMP));
        c.drawRoundRect(x - w / 2, y - h / 2, x + w / 2, y + h / 2, r, r, p);
    }

    void circle(float x, float y, float r, int color) {
        brush(color);
        c.drawCircle(x, y, r, p);
    }

    void oval(float x, float y, float w, float h, int color) {
        brush(color);
        c.drawOval(x - w / 2, y - h / 2, x + w / 2, y + h / 2, p);
    }

    void ring(float x, float y, float r, float width, int ink) {
        stroke(ink, width);
        c.drawCircle(x, y, r, p);
    }

    void segment(float x1, float y1, float x2, float y2, int col, float width) {
        stroke(col, width);
        c.drawLine(x1, y1, x2, y2, p);
    }

    void poly(int color, float... xy) {
        brush(color);
        line.reset();
        line.moveTo(xy[0], xy[1]);
        for (int i = 2; i < xy.length; i += 2) line.lineTo(xy[i], xy[i + 1]);
        line.close();
        c.drawPath(line, p);
    }

    float textStyle(String label, float size, float maxWidth, int color) {
        brush(color);
        p.setTypeface(font);
        p.setTextAlign(Paint.Align.CENTER);
        p.setTextSize(size);
        float measured = p.measureText(label);
        if (measured > maxWidth)
            p.setTextSize(size * maxWidth / measured);
        p.getFontMetrics(metrics);
        return -(metrics.ascent + metrics.descent) * .5f;
    }

    void text(String label, float x, float y, float size, float width, int color) {
        float dy = textStyle(label, size, width, color);
        c.drawText(label, x, y + dy, p);
    }

    void title(String label, float x, float y, float size, float width) {
        float dy = textStyle(label, size, width, INK);
        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(size * .242f);
        p.setColor(0x46235572);
        c.drawText(label, x, y + dy + size * .092f, p);
        p.setColor(WHITE);
        c.drawText(label, x, y + dy, p);
        p.setStyle(Paint.Style.FILL);
        p.setColor(INK);
        c.drawText(label, x, y + dy, p);
    }

    void star(float x, float y, float r, int color) {
        line.reset();
        for (int i = 0; i < 10; i++) {
            float a = (float) (i * PI / 5 - PI / 2), k = i % 2 == 0 ? r : r * .525f;
            float px = x + (float) cos(a) * k, py = y + (float) sin(a) * k;
            if (i == 0)
                line.moveTo(px, py);
            else
                line.lineTo(px, py);
        }
        line.close();
        stroke(color, r * .17f);
        c.drawPath(line, p);
        brush(color);
        c.drawPath(line, p);
    }

    void medal(float x, float y, float r) {
        star(x, y + r * .119f, r, 0xFFDA791D);
        star(x, y, r, GOLD);
        star(x - r * .07f, y - r * .094f, r * .64f, 0xFFFFEA77);
        oval(x - r * .217f, y - r * .272f, r * .32f, r * .16f, 0xFFFFFADA);
    }

    void icon(int kind, float x, float y, float size, int col) {
        c.save();
        c.translate(x, y);
        c.scale(size / 50, size / 50);
        switch (kind) {
            case BACK, NEXT -> {
                if (kind == NEXT)
                    c.scale(-1, 1);
                segment(8, -16, -9, 0, col, 9);
                segment(-9, 0, 8, 16, col, 9);
            }
            case RETURN -> {
                stroke(col, 6);
                c.drawArc(-14, -9, 18, 18, -90, 147, false, p);
                segment(2, -9, -14, -9, col, 6);
                segment(-8, -18, -18, -9, col, 6);
                segment(-18, -9, -8, 0, col, 6);
            }
            case CLOSE -> {
                segment(-13, -13, 13, 13, col, 8);
                segment(-13, 13, 13, -13, col, 8);
            }
            case CHECK -> {
                segment(-16, 0, -5, 12, col, 8);
                segment(-5, 12, 17, -13, col, 8);
            }
            case PLAY -> {
                poly(col, -11, -17, 18, 0, -11, 17);
                stroke(col, 7);
                c.drawPath(line, p);
            }
            case PAUSE -> {
                box(-9, 0, 11, 34, 4, col);
                box(9, 0, 11, 34, 4, col);
            }
            case GEAR -> {
                ring(0, 0, 12, 9, col);
                for (int i = 0; i < 8; i++) {
                    c.rotate(45);
                    box(0, -17, 9, 9, 2.4f, col);
                }
            }
            case SOUND, SILENCE -> {
                poly(col, -19, -7, -12, -7, 0, -17, 0, 17, -12, 7, -19, 7);
                stroke(col, 4);
                c.drawPath(line, p);
                if (kind == SOUND) {
                    stroke(col, 5);
                    c.drawArc(-7, -11, 13, 11, -51, 102, false, p);
                    c.drawArc(-16, -19, 21, 19, -52, 104, false, p);
                } else {
                    segment(9, -6, 21, 6, col, 5);
                    segment(9, 6, 21, -6, col, 5);
                }
            }
            case HOME -> {
                poly(col, -21, -2, 0, -21, 21, -2);
                stroke(col, 5);
                c.drawPath(line, p);
                box(0, 6, 33, 25, 4, col);
                box(0, 13, 10, 13, 2, WHITE);
            }
            case REPEAT, TURN -> {
                stroke(col, 5.7f);
                c.drawArc(-17, -16, 17, 17, -44, 282, false, p);
                poly(col, -14, -23, 2, -14, -12, -6);
                if (kind == TURN)
                    circle(0, 0, 6, col);
            }
            case GRID -> {
                for (int i = -1; i <= 1; i += 2)
                    for (int j = -1; j <= 1; j += 2) box(i * 10, j * 10, 16, 16, 4, col);
            }
            case STAR -> medal(0, 0, 20);
            case HINT -> {
                circle(0, -5, 15, col);
                box(0, 8, 16, 11, 4, col);
                box(0, 17, 12, 4, 2, col);
                segment(-6, -7, -3, -11, WHITE, 4);
            }
            case LOCK -> {
                edge(0, -7, 21, 24, 10, col, 5);
                box(0, 7, 35, 24, 6, col);
                circle(0, 6, 4, WHITE);
            }
            case FLAG -> {
                segment(-11, -20, -11, 18, col, 5);
                poly(col, -11, -19, 20, -10, -11, 1);
            }
            case WHEEL -> {
                ring(0, 0, 19, 5, col);
                circle(0, 0, 7, col);
                for (int i = 0; i < 3; i++) {
                    segment(0, 0, 0, 18, col, 6);
                    c.rotate(120);
                }
            }
            case PLUS, MINUS -> {
                segment(-15, 0, 15, 0, col, 7);
                if (kind == PLUS)
                    segment(0, -15, 0, 15, col, 7);
            }
            case FAST -> {
                for (int j = -1; j <= 1; j += 2) {
                    segment(-17, j * 7 + 8, 0, j * 7 - 4, col, 7);
                    segment(0, j * 7 - 4, 17, j * 7 + 8, col, 7);
                }
            }
            case GIFT -> {
                box(0, 8, 33, 24, 3, CORAL);
                box(0, -4, 39, 9, 3, 0xFFEB544A);
                box(0, 7, 8, 27, 1, GOLD);
                ring(-6, -14, 6, 4, SUN);
                ring(6, -14, 6, 4, SUN);
            }
            case PIN -> {
                circle(0, -5, 16, col);
                poly(col, -14, 2, 0, 21, 14, 2);
                circle(0, -5, 6, WHITE);
            }
        }
        c.restore();
    }

    void panel(float x, float y, float width, float height, float r, int color) {
        box(x, y + 12, width + 1, height + 2, r + 1, 0x25245664);
        box(x, y + 6, width, height, r, tint(color, 0xFF6799A7, .31f));
        box(x, y, width, height, r, color);
        edge(x, y, width - 4, height - 4, r - 2, 0xDAFFFFFF, 4);
    }

    float down(String key) {
        return key.equals(g.pressed) ? 5 : 0;
    }

    void hot(String key, String description, float x, float y, float width, float height) {
        g.hot(key, description, x, y, width, height);
    }

    void round(String key, String name, float x, float y, float size, int glyph, int color) {
        float t = y + down(key);
        if (key.equals(g.pressed))
            box(x, t, size, size, size * .5f, 0xFFE6F8FE);
        else
            panel(x, t, size, size, size * .5f, 0xFFFFFEF6);
        icon(glyph, x, t, size * .625f, color);
        hot(key, name, x, y, size, size);
    }

    void pill(float x, float y, float width, float height, int color) {
        float r = height * .49f;
        box(x, y + 10, width + 4, height + 3, r + 3, 0x33224F60);
        box(x, y + 5, width, height, r, tint(color, INK, .34f));
        grad(x, y, width, height, r, tint(color, WHITE, .18f), color);
        edge(x, y, width - 4, height - 4, r, WHITE, 4);
        edge(x, y - 1, width - 11, height - 11, r - 5, 0x4DFFFFFF, 2);
    }

    void button(
            String key, String label, float x, float y, float width, float height, int color, int glyph) {
        float t = y + down(key);
        pill(x, t, width, height, color);
        float pad = glyph > 0 ? min(height * .61f, width * .261f) : 0;
        if (glyph > 0)
            icon(glyph, x - width * .5f + height * .448f, t, pad, WHITE);
        float tx = x + pad * .421f;
        float size = min(39, height * .43f), space = width - pad - 36;
        text(label, tx, t + 3, size, space, 0x52204654);
        text(label, tx, t, size, space, WHITE);
        hot(key, label, x, y, width, height);
    }

    void badge(float x, float y, float width, float height, String label, int glyph) {
        panel(x, y, width, height, height * .5f, 0xFFFFFCED);
        icon(glyph, x - width * .5f + height * .532f, y, height * .744f, SUN);
        text(label, x + height * .256f, y, height * .461f, width - height * 1.33f, INK);
    }

    void header(String label, boolean game) {
        float cy = top + button * .5f;
        round("back", "返回", left + button / 2, cy, button, BACK, SEA);
        title(label, xm, cy, 51, span - 2 * button - 112);
        round(game ? "pause" : "settings", game ? "暂停" : "设置", right - button / 2, cy, button,
                game ? PAUSE : GEAR, SEA);
    }

    void pages(int index, int n, float y) {
        float gap = n > 5 ? 24 : 37;
        box(xm, y, n * gap + 31, 42, 21, 0x4C173D56);
        for (int i = 0; i < n; i++)
            circle(xm + (i - (n - 1) * .5f) * gap, y, i == index ? 9 : 6, i == index ? GOLD : 0xDCFFFFFF);
    }
}
