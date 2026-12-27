package cn.windfleet.island;

import static java.lang.Math.*;

/** 每块沿 Z 延伸 24 个世界单位，连接处统一采样，驾驶时只复用和移动网格。 */
final class Scenery extends Shape {
    static final int GRASS = 0x92D85D, LEAF = 0x62BB64, PINE = 0x2B9D75, ROAD = 0x66829B, SEA = 0x36C4D9;
    static final int[] ROOF = {0xEE6550, 0x299D9E, 0xE98B37, 0x4483BE, 0xEF8270, 0x57A281};
    static final int[] HOUSE = {0xFFF1C1, 0xFAD495, 0xAEE1DE, 0xFFE6D9};

    Scenery() {
        lowPoly();
    }

    private void tree(double x, double z, double scale, boolean pine) {
        double h = scale;
        if (abs(x) < 14)
            egg(x + .323 * h, -.049, z - .073, h * 1.356, .022, h * .882, 0x53A751);
        cyl(x, h * .754, z, h * .177, h * 1.555, 1, WOOD);
        if (pine) {
            for (int i = 0; i < 3; i++)
                cone(x, h * (1.32 + i * .583), z, (.997 - i * .143) * h, h * .077, h * 1.422, 1,
                        i == 1 ? LEAF : PINE);
        } else {
            egg(x, h * 1.917, z, h * .997, h * 1.097, h * .997, LEAF);
            egg(x + h * .27, h * 2.287, z, h * .845, h * .936, h * .801, 0x9CD647);
            for (int s : SIGNS)
                ball(x + s * .57 * h, h * (2.04 + s * .197), z + h * .774, h * .143, 0xFF8056);
        }
    }

    private void home(double x, double z, int variation) {
        int body = HOUSE[variation % 4], roof = ROOF[variation % 6];
        double side = x > 0 ? 1 : -1;
        egg(x + .569, -.047, z + .331, 4.136, .022, 3.141, 0x5AA656);
        box(x, 1.899, z, 4.88, 3.84, 4.754, body);
        for (int s : SIGNS) {
            slant(x + s * 1.338, 4.644, z, 3.346, .463, 5.444, -s * 31, roof);
            for (int k = 0; k < 2; k++) {
                double y = 1.147 + k * 1.58;
                box(x + s * 1.263, y, z + 2.41, 1.276, 1.298, .157, MILK);
                box(x + s * 1.263, y, z + 2.487, .966, 1.021, .104, GLASS);
                box(x + s * 1.263, y, z + 2.562, .078, 1.064, .088, MILK);
                box(x - side * 2.454, y, z + s * 1.169, .141, 1.249, 1.267, MILK);
                box(x - side * 2.531, y, z + s * 1.169, .138, .945, .968, GLASS);
            }
        }
        slant(x, 3.884, z, 2.455, 2.455, 4.685, 45, body);
        box(x, .959, z + 2.399, 1.03, 2.171, .222, roof);
        box(x + 1.233, 5.083, z - .768, .66, 1.892, .668, body);
        box(x + 1.233, 6.061, z - .768, .816, .239, .815, roof);
        for (int k = -2; k <= 2; k++)
            box(x - side * 2.87, 2.226, z + k * .419, .943, .198, .423, k % 2 == 0 ? roof : MILK);
    }

    private void mill(double x, double z, int variation) {
        cone(x, 3.004, z, 1.883, 1.207, 6.023, 1, MILK);
        cone(x, 6.938, z, 1.713, .073, 1.911, 1, RED);
        box(x, 1.112, z + 1.711, 1.006, 2.233, .369, WOOD);
        cyl(x, 4.947, z + 1.695, .366, 1.431, 2, AMBER);
        for (int i = 0; i < 4; i++) {
            turn(2, 24 + i * 90 + variation * 9, x, 4.947, z + 2.036);
            box(x + 1.683, 4.947, z + 2.036, 3.182, .177, .223, WOOD);
            box(x + 2.191, 5.363, z + 2.051, 2.246, .771, .112, 0xFFF3D0);
            for (int j = 0; j < 3; j++)
                box(x + 1.216 + .887 * j, 5.363, z + 2.131, .061, .858, .077, AMBER);
            reset();
        }
        cyl(x, 4.947, z + 2.334, .378, .262, 2, RED);
    }

    private void lighthouse(double x, double z) {
        cone(x, .702, z, 2.09, 1.74, 1.641, 1, BREAD);
        for (int j = 0; j < 5; j++)
            cone(x, 1.93 + j * 1.168, z, 1.293 - .094 * j, 1.199 - .094 * j, 1.186, 1,
                    j % 2 == 0 ? WHITE : RED);
        cyl(x, 7.421, z, 1.314, .3, 1, DARK);
        cyl(x, 8.012, z, .858, 1.115, 1, GOLD);
        cone(x, 8.934, z, 1.184, .079, .869, 1, RED);
    }

    private void cloud(double x, double y, double z, double a) {
        egg(x, y, z, 2.836 * a, .875 * a, 1.34 * a, WHITE);
        ball(x - .258 * a, y + .714 * a, z, a * 1.342, WHITE);
        ball(x + 1.21 * a, y + .391 * a, z + .113 * a, a * .858, WHITE);
    }

    private void balloon(double x, double y, double z, int c) {
        egg(x, y, z, 1.738, 2.103, 1.738, c);
        cyl(x, y - .078, z, 1.761, .356, 1, MILK);
        box(x, y - 2.713, z, .969, .752, .979, WOOD);
        for (int s : SIGNS) box(x + s * .455, y - 2.164, z, .075, .911, .075, TIRE);
    }

    private void road(int terrain) {
        for (int j = 0; j < 12; j++) {
            double z = -11 + j * 2;
            if (terrain == Fleet.ROAD || terrain == Fleet.RAIL) {
                box(0, -.33, z, 80, .51, 2.015, GRASS);
                box(0, -.131, z, 11.615, .266, 2.014, terrain == Fleet.RAIL ? 0xC5AB82 : ROAD);
                for (int s : SIGNS) {
                    box(s * 5.434, .019, z, .147, .029, 2.017, MILK);
                    box(s * 6.006, .013, z, .636, .174, 2.019, METAL);
                    if (terrain == Fleet.ROAD && j % 2 == 0)
                        box(s * 1.80, .021, z, .134, .021, 1.81, WHITE);
                }
                if (terrain == Fleet.RAIL) {
                    box(0, .058, z, 10.767, .107, .487, WOOD);
                    for (int i = -1; i <= 1; i++)
                        for (int s : SIGNS) box(i * 3.6 + s * .816, .113, z, .163, .129, 2.015, METAL);
                }
            } else {
                box(0, terrain == Fleet.SEA ? -.367 : -9, z, 90, .716, 2.015,
                        terrain == Fleet.SEA ? SEA : 0x9BDCEC);
                for (int s : SIGNS) {
                    if (j % 2 == 0)
                        box(s * 1.8, .012, z, .094, .052, 1.217, 0xB0EFEE);
                    if (j % 3 == 2) {
                        if (terrain == Fleet.SEA) {
                            cone(s * 5.913, .209, z, .342, .219, .519, 1, RED);
                            cyl(s * 5.913, .459, z, .218, .171, 1, MILK);
                        } else
                            ball(s * 5.77, .252, z, .184, MILK);
                    }
                }
            }
        }
    }

    static Shape tile(int terrain, int variant) {
        Scenery m = new Scenery();
        m.road(terrain);
        for (int s : SIGNS) {
            int k = (variant + (s == 1 ? 2 : 0)) % 4;
            if (terrain == Fleet.ROAD || terrain == Fleet.RAIL) {
                if (k == 1)
                    m.mill(s * 11.991, -3.456, k);
                else if (k != 3)
                    m.home(s * 11.207, -4.013, variant + (s == 1 ? 1 : 0));
                else
                    m.tree(s * 11.076, -4.734, 2.203, false);
                m.tree(s * 8.677, 2.526, 1.14 + .236 * k, k % 2 == 0);
                m.tree(s * 13.261, 7.517, 1.921, k % 2 == 1);
                m.tree(s * 9.529, -9.937, 1.061, k != 2);
                m.egg(s * 11.444, -.05, 1.447, 2.093, .022, 1.222, 0x6BB74D);
                if (k == 3) {
                    for (int j = -1; j <= 1; j++) {
                        m.cyl(s * 8.3, .3, 6.38 + j * .574, .036, .681, 1, LEAF);
                        m.ball(s * 8.3, .678, 6.38 + j * .574, .202, j == 0 ? GOLD : ROSE);
                    }
                } else if (k == 2) {
                    m.box(s * 6.569, .962, -6.031, .115, 2.022, .121, DARK);
                    m.box(s * 6.568, 1.933, -6.026, .899, .638, .109, BLUE);
                    m.box(s * 6.568, 1.928, -5.956, .542, .086, .089, WHITE);
                    for (int i : SIGNS)
                        m.slant(s * 6.568 + .133, 1.928 + i * .073, -5.952, .233, .077, .094, i * -33,
                                WHITE);
                } else if (k == 1) {
                    for (int j = 0; j < 3; j++) {
                        double z = 4.034 + j * 1.488;
                        m.box(s * 6.037, .174, z, .394, .133, .395, AMBER);
                        m.cone(s * 6.037, .498, z, .183, .045, .575, 1, 0xFD7441);
                        m.cyl(s * 6.037, .547, z, .118, .105, 1, MILK);
                    }
                }
                for (int i = -3; i <= 3; i++) {
                    m.cyl(s * 7.255, .423, i * 3.487, .083, .943, 1, MILK);
                    m.egg(s * 7.793, .322, i * 3.487 + .593, .566, .481, .851, LEAF);
                    m.ball(s * 7.361, .617, i * 3.487 + .938, .162, i % 2 == 0 ? GOLD : ROSE);
                }
                for (int i = -1; i <= 1; i++) m.box(s * 7.253, .566, i * 8, .1, .141, 8.081, MILK);
                m.cyl(s * 6.56, 1.943, 7.2, .096, 3.961, 1, DARK);
                m.box(s * 6.349, 3.897, 7.2, .841, .113, .176, DARK);
                m.cone(s * 6.001, 3.753, 7.2, .338, .144, .299, 1, AMBER);
                m.ball(s * 6.001, 3.634, 7.2, .167, MILK);
            } else if (terrain == Fleet.SEA) {
                m.egg(s * 14.111, -.187, -2.571, 6.12, 1.556, 6.132, BREAD);
                if (k == 0)
                    m.lighthouse(s * 13.644, -3.614);
                else if (k == 2)
                    m.mill(s * 14.115, -1.771, k);
                else
                    m.home(s * 13.61, -2.024, k);
                m.tree(s * 11.782, .043, 1.577, false);
                for (int i = -4; i <= 4; i++)
                    m.box(s * (2.937 + i * .39), .009, i * 2.261, .613, .031, .076, 0x8AE7E9);
            } else {
                m.cloud(s * 10.77, -1.47, -5.001, 1.561);
                m.cloud(s * 8.796, -2.814, 4.313, 2.256);
                m.balloon(s * (12.04 + k * 3), 2.514 + k, 1.991, ROOF[k]);
            }
            m.egg(s * 31.155, terrain == Fleet.SKY ? -8.617 : -.425, 0, 15.911, 6.613 + k * 2.437, 13.877,
                    terrain == Fleet.SEA ? 0x55BCA6 : 0x6CC787);
            m.cloud(s * (15.109 + k * 4.111), 11.811 + k * 1.843, -1.512, 1.413);
        }
        return m.finish();
    }

    static Shape star() {
        Shape m = new Shape();
        for (int i = 0; i < 10; i++) {
            double a = PI / 2 + i * PI / 5, b = a + PI / 5, r = i % 2 == 0 ? 1 : .533,
                   t = i % 2 == 1 ? 1 : .533;
            double x = cos(a) * r, y = sin(a) * r, u = cos(b) * t, v = sin(b) * t;
            m.triangle(0, 0, x, y, u, v, .02, AMBER);
            m.triangle(0, .016, x * .89, y * .89 + .036, u * .89, v * .89 + .036, .049,
                    i % 2 == 0 ? 0xFFCE20 : 0xFFE34A);
        }
        for (int s : SIGNS) m.egg(s * .218, .064, .099, .061, .107, .061, DARK);
        m.egg(-.329, .311, .069, .153, .064, .042, MILK);
        return m.finish();
    }

    static Shape shadow() {
        Shape m = new Shape();
        m.box(0, 0, 0, 2, .01, 2, DARK);
        return m.finish();
    }
}
