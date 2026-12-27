package cn.windfleet.island;

import static java.lang.Math.*;

import java.util.ArrayList;
import java.util.Arrays;

/** 使用同一份几何为 OpenGL 和离线图鉴提供网格。Y 轴朝上，车头向负 X。 */
public class Shape {
    static final int STILL = 0, ROLL = 1, PIVOT = 2, LIFT = 3, ROTOR = 4, SLIDE = 5;
    static final int STRIDE = 9;
    static final int MILK = 0xFFF6DB, WHITE = 0xF9FCFF, GLASS = 0x23759C, SKY = 0x60D4E8, TIRE = 0x253044,
                     RUBBER = 0x3D4960, DARK = 0x193C51, STEEL = 0x8BA9BB, METAL = 0xD1E4E5,
                     GOLD = 0xFFBD27, AMBER = 0xFF8A21, RED = 0xEF4541, BLUE = 0x3688E4, MINT = 0x25C6A1,
                     GREEN = 0x87C946, WOOD = 0xAB643E, BREAD = 0xF5C475, ROSE = 0xF17797,
                     PURPLE = 0x9668D9;
    static final int[] SIGNS = {-1, 1};

    static final class Part {
        final int start, motion;
        int count;
        final float x, y, z, ax, ay, az, amount;

        Part(int first, int motion, double x, double y, double z, double ax, double ay, double az,
                double amount) {
            start = first;
            this.motion = motion;
            this.x = (float) x;
            this.y = (float) y;
            this.z = (float) z;
            this.ax = (float) ax;
            this.ay = (float) ay;
            this.az = (float) az;
            this.amount = (float) amount;
        }
    }

    final ArrayList<Part> parts = new ArrayList<>();
    private Part segment;
    float[] v = new float[8192];
    int size;
    final float[] min = {10000, 10000, 10000}, max = {-10000, -10000, -10000};
    private double rotX, rotY, rotZ, co = 1, si;
    private int spin;
    private float cr, cg, cb;
    private boolean simple;
    private int sides = 20;
    private final double[][] grid = new double[16][6];

    Shape() {
        fixed();
    }

    void lowPoly() {
        simple = true;
        sides = 9;
    }

    int vertices() {
        return size / STRIDE;
    }

    private void flush() {
        if (segment != null && vertices() > segment.start) {
            segment.count = vertices() - segment.start;
            parts.add(segment);
        }
        segment = null;
    }

    void part(int motion, double x, double y, double z, double ax, double ay, double az, double amount) {
        flush();
        segment = new Part(vertices(), motion, x, y, z, ax, ay, az, amount);
    }

    void fixed() {
        part(STILL, 0, 0, 0, 0, 1, 0, 0);
    }

    void pivot(double x, double y, double z, double angle) {
        part(PIVOT, x, y, z, 0, 0, 1, angle);
    }

    void lift(double up) {
        part(LIFT, 0, 0, 0, 0, 1, 0, up);
    }

    void rotor(double x, double y, double z, int axis) {
        part(ROTOR, x, y, z, axis == 0 ? 1 : 0, axis == 1 ? 1 : 0, axis == 2 ? 1 : 0, 1080);
    }

    Shape finish() {
        flush();
        v = Arrays.copyOf(v, size);
        return this;
    }

    static int shade(int c, double m) {
        return (int) min(255, (c >> 16 & 255) * m) << 16 | (int) min(255, (c >> 8 & 255) * m) << 8
                | (int) min(255, (c & 255) * m);
    }

    void color(int c) {
        cr = ((c >> 16) & 255) / 255f;
        cg = ((c >> 8) & 255) / 255f;
        cb = (c & 255) / 255f;
    }

    // 组件可以在局部坐标下造型。旋转顶点时同步旋转法线，确保高光连续。
    void turn(int axis, double angle, double x, double y, double z) {
        spin = axis + 1;
        co = cos(toRadians(angle));
        si = sin(toRadians(angle));
        rotX = x;
        rotY = y;
        rotZ = z;
    }

    void reset() {
        spin = 0;
    }

    void put(double x, double y, double z, double a, double b, double c) {
        if (spin == 3) {
            double t = x - rotX, h = y - rotY;
            x = rotX + co * t - si * h;
            y = rotY + si * t + co * h;
            t = a;
            a = a * co - b * si;
            b = t * si + b * co;
        } else if (spin == 2) {
            double t = x - rotX, h = z - rotZ;
            x = rotX + co * t + si * h;
            z = rotZ - si * t + co * h;
            t = a;
            a = a * co + c * si;
            c = -t * si + c * co;
        } else if (spin == 1) {
            double t = y - rotY, h = z - rotZ;
            y = rotY + co * t - si * h;
            z = rotZ + si * t + co * h;
            t = b;
            b = b * co - c * si;
            c = t * si + c * co;
        }
        if (size + STRIDE > v.length)
            v = Arrays.copyOf(v, v.length * 2);
        if (x < min[0])
            min[0] = (float) x;
        if (x > max[0])
            max[0] = (float) x;
        if (y < min[1])
            min[1] = (float) y;
        if (y > max[1])
            max[1] = (float) y;
        if (z < min[2])
            min[2] = (float) z;
        if (z > max[2])
            max[2] = (float) z;
        v[size++] = (float) x;
        v[size++] = (float) y;
        v[size++] = (float) z;
        v[size++] = (float) a;
        v[size++] = (float) b;
        v[size++] = (float) c;
        v[size++] = cr;
        v[size++] = cg;
        v[size++] = cb;
    }

    void emit(double[] p) {
        put(p[0], p[1], p[2], p[3], p[4], p[5]);
    }

    void quad(int a, int b, int c, int d) {
        emit(grid[a]);
        emit(grid[b]);
        emit(grid[c]);
        emit(grid[c]);
        emit(grid[d]);
        emit(grid[a]);
    }

    void box(double x, double y, double z, double w, double h, double d, int color) {
        round(x, y, z, w, h, d, 0, color);
    }

    void soft(double x, double y, double z, double w, double h, double d, int color) {
        round(x, y, z, w, h, d, min(.13, min(w, min(h, d)) * .28), color);
    }

    /** 六个面在圆角处共享球面法线，无需加载外部模型。 */
    void round(double x, double y, double z, double w, double h, double d, double radius, int color) {
        color(color);
        double[] center = {x, y, z}, range = {w * .5, h * .5, d * .5};
        double r = simple ? 0 : min(radius, .98 * min(range[0], min(range[1], range[2])));
        int n = r > 0 ? 4 : 2;
        for (int k = 0; k < 3; k++)
            for (int side : SIGNS) {
                int a = (k + 1) % 3, b = (k + 2) % 3;
                for (int i = 0; i < n; i++)
                    for (int j = 0; j < n; j++) {
                        double[] p = grid[i * n + j];
                        double s = i < n / 2 ? -1 : 1, t = j < n / 2 ? -1 : 1;
                        double na = n == 4 && (i == 0 || i == 3) ? s : 0,
                               nb = n == 4 && (j == 0 || j == 3) ? t : 0;
                        double q = 1 / sqrt(1 + na * na + nb * nb);
                        p[k + 3] = side * q;
                        p[a + 3] = na * q;
                        p[b + 3] = nb * q;
                        p[k] = center[k] + side * (range[k] - r) + p[k + 3] * r;
                        p[a] = center[a] + s * (range[a] - r) + p[a + 3] * r;
                        p[b] = center[b] + t * (range[b] - r) + p[b + 3] * r;
                    }
                for (int i = 0; i < n - 1; i++)
                    for (int j = 0; j < n - 1; j++) {
                        int f = i * n + j;
                        if (side > 0)
                            quad(f, f + n, f + n + 1, f + 1);
                        else
                            quad(f, f + 1, f + n + 1, f + n);
                    }
            }
    }

    void slant(double x, double y, double z, double w, double h, double d, double angle, int color) {
        turn(2, angle, x, y, z);
        soft(x, y, z, w, h, d, color);
        reset();
    }

    void beam(double x1, double y1, double x2, double y2, double z, double h, double d, int color) {
        slant((x1 + x2) / 2, (y1 + y2) / 2, z, hypot(x2 - x1, y2 - y1) + h * .45, h, d,
                toDegrees(atan2(y2 - y1, x2 - x1)), color);
    }

    void ball(double x, double y, double z, double r, int color) {
        egg(x, y, z, r, r, r, color);
    }

    void egg(double x, double y, double z, double a, double b, double c, int color) {
        color(color);
        int u = simple ? 9 : 18, v = simple ? 5 : 10;
        for (int i = 0; i < u; i++)
            for (int j = 0; j < v; j++) {
                for (int l = 0; l < 4; l++) {
                    double phi = PI * ((j + (l == 1 || l == 2 ? 1 : 0)) / (double) v - .5);
                    double theta = 2 * PI * (i + (l >= 2 ? 1 : 0)) / u;
                    double dx = cos(theta) * cos(phi), dy = sin(phi), dz = sin(theta) * cos(phi);
                    double nx = dx / a, ny = dy / b, nz = dz / c,
                           inv = 1 / sqrt(nx * nx + ny * ny + nz * nz);
                    double[] p = grid[l];
                    p[0] = x + dx * a;
                    p[1] = y + dy * b;
                    p[2] = z + dz * c;
                    p[3] = nx * inv;
                    p[4] = ny * inv;
                    p[5] = nz * inv;
                }
                quad(0, 1, 2, 3);
            }
    }

    void cyl(double x, double y, double z, double r, double len, int axis, int color) {
        cone(x, y, z, r, r, len, axis, color);
    }

    void cone(double x, double y, double z, double r1, double r2, double len, int axis, int color) {
        color(color);
        int a = (axis + 1) % 3, b = (axis + 2) % 3, n = (r1 + r2 < .24 ? max(7, sides / 2) : sides);
        double slope = (r1 - r2) / len, inv = 1 / sqrt(1 + slope * slope);
        for (int i = 0; i < n; i++) {
            for (int l = 0; l < 4; l++) {
                int s = l >= 2 ? 1 : -1;
                double theta = 2 * PI * (i + (l == 1 || l == 2 ? 1 : 0)) / n;
                double ca = cos(theta), sa = sin(theta), r = s < 0 ? r1 : r2;
                double[] p = grid[l];
                p[0] = x;
                p[1] = y;
                p[2] = z;
                p[axis] += s * len * .5;
                p[a] += r * ca;
                p[b] += r * sa;
                p[axis + 3] = slope * inv;
                p[a + 3] = ca * inv;
                p[b + 3] = sa * inv;
            }
            quad(0, 1, 2, 3);
            for (int s : SIGNS) {
                double[] f = grid[4];
                f[0] = x;
                f[1] = y;
                f[2] = z;
                f[axis] += s * len * .5;
                for (int k = 0; k < 5; k++) {
                    grid[k][axis + 3] = s;
                    grid[k][a + 3] = 0;
                    grid[k][b + 3] = 0;
                }
                emit(f);
                emit(grid[s < 0 ? 1 : 3]);
                emit(grid[s < 0 ? 0 : 2]);
            }
        }
    }

    void triangle(double x1, double y1, double x2, double y2, double x3, double y3, double z, int color) {
        color(color);
        double n = ((x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1)) < 0 ? -1 : 1;
        put(x1, y1, z, 0, 0, 1);
        if (n > 0) {
            put(x2, y2, z, 0, 0, 1);
            put(x3, y3, z, 0, 0, 1);
        } else {
            put(x3, y3, z, 0, 0, 1);
            put(x2, y2, z, 0, 0, 1);
        }
    }
}
