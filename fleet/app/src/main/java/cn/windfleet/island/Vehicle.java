package cn.windfleet.island;

import static java.lang.Math.*;

/** 车库、驾驶和图鉴共用的玩具装配件。尺度采用模型单位，轮胎接地点为 y=0。 */
class Vehicle extends Shape {
    final int id, paint;

    Vehicle(Fleet f) {
        id = f.id;
        paint = f.paint;
    }

    static Shape make(Fleet f) {
        int t = f.id;
        Vehicle m;
        if (t == 20 || t == 21 || t >= 32 && t < 56 || t == 94 || t == 95) {
            Transit v = new Transit(f);
            if (t == 21 || t >= 32 && t < 40)
                v.boat();
            else if (t >= 48 && t < 56)
                v.train();
            else
                v.air();
            m = v;
        } else if (t < 8 || t >= 24 && t < 32 || t >= 56 && t < 72) {
            WorkTruck v = new WorkTruck(f);
            if (t < 8)
                v.build();
            else if (t < 32)
                v.farm();
            else
                v.freight();
            m = v;
        } else {
            TownCar v = new TownCar(f);
            v.assemble();
            m = v;
        }
        return m.finish();
    }

    /** 轮胎带侧壁、轮毂和螺钉，每根车轴单独旋转。 */
    void axle(double x, double r, double z, double width, int hub) {
        part(ROLL, x, r, 0, 0, 0, 1, 360);
        for (int s : SIGNS) {
            double side = s * z, face = s * (z + width * .5);
            cyl(x, r, side, r, width, 2, TIRE);
            cone(x, r, face + s * .035, r * (s > 0 ? 1 : .88), r * (s > 0 ? .88 : 1), .075, 2, RUBBER);
            cyl(x, r, face + s * .07, r * .77, .025, 2, TIRE);
            cyl(x, r, face + s * .085, r * .61, .058, 2, hub);
            cyl(x, r, face + s * .12, r * .32, .035, 2, shade(hub, .76));
            cyl(x, r, face + s * .145, r * .21, .04, 2, METAL);
            for (int i = 0; i < 5; i++) {
                double a = PI * 2 * i / 5;
                cyl(x + cos(a) * r * .455, r + sin(a) * r * .455, face + s * .125, r * .069, .023, 2,
                        STEEL);
            }
        }
        fixed();
    }

    void track(double x, double len, double z, double height, int accent) {
        for (int s : SIGNS) {
            round(x, height * .52, z * s, len, height, .44, height * .47, TIRE);
            round(x, height * .52, (z + .23) * s, len - .21, height * .7, .06, height * .31, RUBBER);
            for (int i = 0; i < 5; i++) {
                double a = x + (i - 2) * (len - height) * .238;
                cyl(a, height * .5, s * (z + .26), height * .315, .08, 2, i % 4 == 0 ? accent : STEEL);
                cyl(a, height * .5, s * (z + .31), height * .154, .05, 2, DARK);
                cyl(a, height * .5, s * (z + .35), height * .082, .04, 2, WHITE);
            }
            for (int i = -5; i <= 5; i++)
                for (int k : SIGNS)
                    box(x + i * len * .076, height * (.52 + .48 * k), s * z, .09, .066, .46, RUBBER);
        }
    }

    void beacon(double x, double y, double z, int c) {
        cyl(x, y + .035, z, .134, .071, 1, DARK);
        cone(x, y + .138, z, .113, .093, .16, 1, c);
        cyl(x, y + .224, z, .075, .015, 1, MILK);
    }

    void lights(double x, double y, double half, boolean rear) {
        for (int s : SIGNS) {
            int d = rear ? 1 : -1;
            cyl(x, y, half * s, .146, .064, 0, rear ? DARK : STEEL);
            cyl(x + .044 * d, y, half * s, .111, .051, 0, rear ? RED : 0xFFF5AB);
            cyl(x + .078 * d, y + .018, half * s, .062, .018, 0, rear ? 0xFF8470 : WHITE);
        }
    }

    void bumper(double x, double y, double width) {
        soft(x, y, 0, .20, .17, width, METAL);
        for (int s : SIGNS) soft(x, y, s * width * .39, .218, .18, .11, RUBBER);
    }

    void back(double x, double y, double w) {
        lights(x, y, w * .36, true);
        bumper(x + .03, y - .23, w);
        soft(x + .046, y, 0, .068, .17, .47, GOLD);
    }

    void grille(double x, double y, double w) {
        soft(x, y, 0, .065, .33, w, DARK);
        for (int i = -1; i <= 1; i++) box(x - .04, y + i * .086, 0, .025, .025, w * .85, STEEL);
        cyl(x - .06, y, 0, .096, .034, 0, MILK);
        cyl(x - .08, y, 0, .06, .03, 0, AMBER);
    }

    void rescueBar(double x, double y) {
        soft(x, y, 0, .32, .09, 1.0, DARK);
        soft(x, y + .098, 0, .26, .15, .94, WHITE);
        for (int s : SIGNS) soft(x, y + .11, s * .354, .28, .165, .36, s > 0 ? RED : BLUE);
    }

    void glass(double x, double y, double z, double w, double h) {
        round(x, y, z, w, h, .078, .039, DARK);
        round(x, y, z + copy(.03, z), w - .075, h - .082, .055, .027, GLASS);
        if (w > .52 && h > .40) {
            slant(x - w * .21, y + h * .06, z + copy(.061, z), .057, h * .56, .009, -23, SKY);
            slant(x - w * .21 + .098, y + h * .14, z + copy(.061, z), .025, h * .37, .009, -23, SKY);
        }
    }

    private double copy(double value, double sign) {
        return Math.copySign(value, sign);
    }

    /** 带转向灯、后视镜、遮阳板、侧窗和门把手的圆角驾驶室。 */
    void cab(double x, double base, double len, double w, double ht, int c, int top) {
        double mid = base + ht * .5, f = x - len * .5, g = base + ht * .62;
        round(x, mid, 0, len, ht, w, .17, c);
        round(x, g, 0, len + .025, ht * .476, w + .035, .14, DARK);
        round(x, g + .01, 0, len + .052, ht * .391, w + .066, .125, GLASS);
        for (int s : SIGNS) {
            soft(x + len * .37, g, s * (w * .5 + .044), .099, .45 * ht, .058, c);
            soft(x - len * .37, g, s * (w * .5 + .044), .098, .46 * ht, .056, c);
            soft(x + len * .22, base + .283 * ht, s * (w * .5 + .025), .222, .057, .052, DARK);
            soft(f + .10, base + .20 * ht, s * w * .45, .08, .067, .15, AMBER);
            soft(f + .121, g + .052, s * (w * .5 + .115), .08, .081, .315, DARK);
            soft(f + .08, g + .014, s * (w * .5 + .245), .13, .266, .17, DARK);
            slant(x - .13, g, s * (w * .5 + .036), .066, .31 * ht, .015, -24, SKY);
            soft(f - .03, g + .059, s * w * .26, .024, ht * .3, .051, SKY);
        }
        soft(x - .043, base + ht - .026, 0, len + .12, .16, w + .085, top);
        lights(f, base + ht * .174, w * .333, false);
        grille(f - .011, base + ht * .166, w * .361);
        bumper(f - .056, base + .026, w + .05);
    }

    void truck(int c, boolean three) {
        soft(0, .626, 0, 4.38, .30, 1.61, DARK);
        soft(.65, .83, 0, 3.02, .196, 1.744, STEEL);
        cab(-1.49, .731, 1.482, 1.733, 1.66, c, c == WHITE ? BLUE : MILK);
        axle(-1.45, .488, .793, .29, MILK);
        axle(1.525, .488, .793, .29, MILK);
        if (three)
            axle(.46, .488, .793, .29, MILK);
        back(2.201, .767, 1.65);
        for (int s : SIGNS) {
            soft(-.38, .61, s * .835, .63, .36, .24, METAL);
            for (int i = -1; i <= 1; i++) box(-.38 + i * .121, .61, s * .963, .032, .24, .02, STEEL);
        }
    }

    void boxBody(double x, double y, double len, double ht, int c) {
        soft(x, y, 0, len, ht, 1.735, c);
        double tail = x + len * .5;
        for (int s : SIGNS) {
            soft(x, y - ht * .38, s * .88, len - .14, .072, .04, MILK);
            soft(tail, y, s * .393, .046, ht - .148, .744, shade(c, .85));
            box(tail + .046, y, s * .21, .06, ht * .76, .038, METAL);
            box(tail + .062, y - ht * .22, s * .21, .066, .064, .18, STEEL);
        }
    }

    void crate(double x, double y, double z, double w, double h, double d, int c) {
        soft(x, y, z, w, h, d, c);
        for (int s : SIGNS) box(x + s * w * .31, y, z, w * .09, h + .012, d + .023, shade(c, .79));
        box(x, y + .007, z, .077, h + .028, d + .029, MILK);
    }

    void tank(double x, double y, double length, int c) {
        cyl(x, y, 0, .747, length, 0, c);
        for (int s : SIGNS) {
            egg(x + s * length * .5, y, 0, .197, .747, .747, c);
            cyl(x + s * length * .29, y, 0, .766, .101, 0, METAL);
        }
        cyl(x, y + .751, 0, .244, .102, 1, DARK);
        cyl(x, y + .83, 0, .255, .077, 1, c);
    }

    void emergency(double x, double y, double z) {
        soft(x, y, z, .54, .182, .067, RED);
        soft(x, y, z, .182, .54, .072, RED);
    }

    void flag(double x, double y, double z, int c) {
        cyl(x, y + .343, z, .03, .731, 1, METAL);
        triangle(x, y + .737, x, y + .38, x + .54, y + .56, z, c);
    }

    void windows(double x, double y, double length, double z, int n, double h) {
        double w = length / n;
        for (int s : SIGNS)
            for (int i = 0; i < n; i++) glass(x - length * .5 + w * (i + .5), y, s * z, w - .07, h);
    }

    void boom(double x1, double y1, double x2, double y2, double z, int color) {
        beam(x1, y1, x2, y2, z, .285, .285, color);
        for (int s : SIGNS) {
            cyl(x1, y1, z + s * .156, .145, .055, 2, DARK);
            cyl(x1, y1, z + s * .19, .078, .035, 2, METAL);
        }
    }

    void tipper(double x, double y, double len, double ht, int c) {
        soft(x, y, 0, len, .18, 1.83, shade(c, .78));
        for (int s : SIGNS) {
            soft(x + s * (len / 2 - .06), y + ht / 2, 0, .14, ht, 1.83, c);
            soft(x, y + ht / 2, s * .85, len, ht, .14, c);
            soft(x, y + ht, s * .871, len + .09, .14, .16, shade(c, .92));
            for (int i = -2; i <= 2; i++)
                box(x + i * len * .18, y + ht / 2, s * .93, .083, ht * .86, .067, shade(c, .84));
        }
    }
}
