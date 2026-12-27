package cn.windfleet.island;

/** 乘用车、街头店铺、骑行和救援类车辆。 */
final class TownCar extends Vehicle {
    TownCar(Fleet f) {
        super(f);
    }

    void assemble() {
        switch (id) {
            case 8, 9, 11, 15, 84, 87 -> bus();
            case 10, 12, 14, 18, 88, 90, 93 -> sedan();
            case 13, 16, 17, 19, 22 -> rescue();
            case 23, 72, 73, 74, 75, 79, 89 -> bike();
            case 76, 77, 78, 91, 92 -> sport();
            default -> store();
        }
    }

    void sedan() {
        int c = paint;
        boolean jeep = id == 88 || id == 90 || id == 93;
        boolean open = id == 14 || id == 90;
        double r = jeep ? .556 : .428, floor = jeep ? .671 : .474;
        round(0, floor + .331, 0, 4.263, .875, 1.893, .297, c);
        round(-.077, floor + .606, 0, 4.011, .549, 1.781, .227, c);
        if (!open) {
            round(.154, floor + 1.132, 0, 2.826, .996, 1.683, .22, DARK);
            round(.154, floor + 1.166, 0, 2.862, .859, 1.712, .187, GLASS);
            soft(.161, floor + 1.638, 0, 2.737, .164, 1.719, (id == 10 || id == 88) ? MILK : c);
            for (int s : SIGNS) {
                for (int i = -1; i <= 1; i++)
                    soft(.181 + i * 1.169, floor + 1.164, s * .852, .099, .829, .073, c);
                for (int i = 0; i <= 1; i++)
                    slant(-.629 + i * 1.228, floor + 1.183, s * .861, .089, .53, .016, -27, SKY);
            }
        } else {
            round(.494, floor + .872, 0, 1.934, .176, 1.364, .084, TIRE);
            slant(-.786, floor + 1.14, 0, .142, .765, 1.654, -35, GLASS);
            for (int s : SIGNS) {
                soft(.523, floor + 1.07, s * .394, .284, .717, .626, MILK);
                soft(.616, floor + 1.469, s * .394, .29, .282, .453, MILK);
            }
            if (id == 90) {
                for (int s : SIGNS) {
                    beam(-.835, 1.403, -.501, 2.263, s * .741, .117, .126, DARK);
                    beam(-.501, 2.263, 1.292, 2.207, s * .741, .117, .126, DARK);
                    beam(1.292, 2.207, 1.675, 1.36, s * .741, .117, .126, DARK);
                }
                soft(.37, 2.28, 0, 1.883, .128, 1.611, TIRE);
            }
        }
        for (int s : SIGNS) {
            soft(-.949, floor + 1.003, s * .981, .248, .166, .24, c);
            for (int i = 0; i < 2; i++)
                soft(-.058 + i * 1.122, floor + .581, s * .951, .19, .053, .054, MILK);
            if (id == 18) {
                soft(0, floor + .342, s * .953, 1.718, .631, .066, WHITE);
                cyl(-.139, floor + .341, s * 1.002, .236, .083, 2, GOLD);
            }
            if (id == 10)
                for (int i = -4; i <= 4; i++)
                    box(i * .181, floor + .366, s * .954, .156, .14, .036, i % 2 == 0 ? TIRE : MILK);
        }
        grille(-2.15, floor + .325, .74);
        lights(-2.11, floor + .422, .636, false);
        bumper(-2.102, floor + .073, 1.704);
        back(2.123, floor + .322, 1.673);
        if (id == 18)
            rescueBar(.11, floor + 1.783);
        if (id == 10)
            soft(.019, floor + 1.849, 0, .457, .286, .951, GOLD);
        if (id == 88) {
            cyl(2.206, 1.363, 0, .58, .354, 0, TIRE);
            cyl(2.4, 1.363, 0, .366, .074, 0, METAL);
            soft(.269, 2.477, 0, 2.267, .153, 1.613, DARK);
            crate(.588, 2.785, 0, 1.055, .508, 1.346, BREAD);
        }
        axle(-1.334, r, jeep ? .939 : .824, jeep ? .394 : .285, MILK);
        axle(1.334, r, jeep ? .939 : .824, jeep ? .394 : .285, MILK);
        if (id == 93)
            for (int s : SIGNS) cyl(0, .78, s * 1.112, .236, 4.256, 0, GOLD);
    }

    void bus() {
        int c = paint;
        boolean tall = id == 11, open = id == 15 || id == 87;
        double len = id == 9 ? 4.071 : 4.91, top = tall ? 3.487 : 2.392;
        round(0, 1.043, 0, len, 1.146, 1.933, .227, c);
        if (id == 9) {
            soft(-2.293, .921, 0, 1.334, .777, 1.977, c);
            lights(-2.937, .993, .656, false);
            grille(-2.962, .973, .968);
            bumper(-2.942, .649, 1.88);
            beacon(.817, top + .112, 0, AMBER);
        } else {
            lights(-len * .498, .946, .661, false);
            grille(-len * .505, .923, .631);
            bumper(-len * .5, .687, 1.826);
        }
        for (int i = 0; i <= (tall ? 1 : 0); i++) {
            double y = 1.836 + i * 1.092;
            if (open) {
                for (int j = -2; j <= 2; j++) {
                    soft(j * .998, y, 0, .09, 1.255, 1.747, MILK);
                    soft(j * .998 + .227, 1.543, 0, .55, .093, 1.444, WOOD);
                }
            } else {
                round(0, y, 0, len - .053, 1.153, 1.854, .18, c);
                if (id == 84) {
                    for (int s : SIGNS) {
                        soft(0, y, s * .934, 3.937, .75, .095, WOOD);
                        for (int j = -7; j <= 7; j++)
                            soft(.244 * j, y - .03, s * .973, .203, .429 + .036 * (j % 4), .101,
                                    new int[] {MILK, AMBER, MINT, RED, GOLD}[Math.floorMod(j, 5)]);
                    }
                } else
                    windows(.032, y, len - .142, .923, id == 9 ? 5 : 6, .807);
            }
            round(-len * .483, y, 0, .224, .846, 1.706, .104, GLASS);
            soft(-len * .507, y, 0, .029, .835, .066, STEEL);
            round(len * .487, y, 0, .173, .741, 1.563, .081, DARK);
            soft(0, y - .512, 0, len + .013, .133, 1.941, id == 9 ? TIRE : MILK);
        }
        round(0, top, 0, len + .105, .214, 1.978, .103, id == 9 ? c : MILK);
        if (!open && id != 9)
            soft(.477, top + .131, 0, 1.477, .168, 1.202, METAL);
        if (id == 87) {
            for (int i = -2; i <= 2; i++) {
                soft(i * .937, 2.481, 0, .479, .177, 2.024, AMBER);
            }
            cone(-2.456, 1.782, 0, .113, .233, .777, 1, RUBBER);
            cyl(-2.456, 2.115, 0, .258, .112, 1, RED);
        }
        back(len / 2, .893, 1.849);
        axle(-1.63, .506, .826, .293, MILK);
        axle(1.557, .506, .826, .293, MILK);
        if (!open && id != 84) {
            // 开门动作保持门板始终贴着车侧。
            part(SLIDE, 0, 0, 0, 1, 0, 0, .597);
            soft(-.752, 1.408, 1.005, .72, 1.718, .116, shade(c, .834));
            glass(-.752, 1.705, 1.073, .557, .867);
            soft(-.752, .689, 1.046, .651, .124, .141, STEEL);
        }
    }

    void rescue() {
        int c = paint;
        truck(c, id == 22);
        if (id == 13) {
            boxBody(.739, 1.832, 2.907, 1.886, MILK);
            soft(-.347, 2.674, 0, 3.385, .459, 1.757, MILK);
            windows(.537, 1.968, 1.997, .901, 2, .689);
            for (int s : SIGNS) soft(.732, 1.396, s * .902, 2.91, .204, .081, c);
            soft(1.921, 1.816, .919, .466, 1.644, .081, shade(c, .88));
            soft(.413, 2.911, 0, 1.615, .135, 1.336, SKY);
        } else if (id == 17) {
            boxBody(.716, 1.761, 2.808, 1.674, c);
            rescueBar(-1.341, 2.456);
            for (int s : SIGNS) {
                soft(.717, 1.458, s * .915, 2.812, .154, .104, RED);
                emergency(.754, 1.994, s * .937);
            }
            soft(2.156, 1.46, 0, .066, .147, 1.527, RED);
        } else if (id == 19) {
            tipper(.658, .966, 2.692, .322, GOLD);
            beacon(-1.533, 2.497, 0, AMBER);
            pivot(.053, 1.332, 0, 19);
            boom(.053, 1.332, 2.463, 2.544, 0, RUBBER);
            boom(2.463, 2.544, 2.825, 2.582, 0, STEEL);
            cyl(2.794, 1.978, 0, .033, 1.181, 1, DARK);
            cyl(2.794, 1.357, 0, .192, .154, 2, RED);
        } else {
            boxBody(.677, 1.511, 2.756, 1.28, c);
            rescueBar(-1.569, 2.469);
            for (int s : SIGNS) {
                for (int k = -1; k <= 1; k++) {
                    double a = .687 + k * .816;
                    soft(a, 1.489, s * .887, .73, .879, .079, METAL);
                    for (int j = -2; j <= 2; j++) box(a, 1.479 + j * .12, s * .943, .62, .043, .046, STEEL);
                }
                if (id == 16) {
                    cyl(1.25, 1.59, s * .996, .413, .169, 2, MILK);
                    cyl(1.25, 1.59, s * 1.087, .26, .063, 2, RED);
                }
            }
            cyl(.094, 2.318, 0, .498, .314, 1, DARK);
            double angle = id == 22 ? 18 : 1;
            pivot(-.314, 2.455, 0, id == 22 ? 33 : 17);
            turn(2, angle, -.314, 2.455, 0);
            for (int s : SIGNS) soft(1.593, 2.55, s * .512, 4.164, .164, .134, id == 22 ? MILK : STEEL);
            for (int i = 0; i < 11; i++) box(-.352 + i * .385, 2.554, 0, .104, .113, 1.093, METAL);
            reset();
        }
    }

    private void rim(double x, double r, double z, double width, int c) {
        part(ROLL, x, r, z, 0, 0, 1, 360);
        cyl(x, r, z, r, width, 2, TIRE);
        cyl(x, r, z, r * .736, width + .044, 2, METAL);
        for (int i = 0; i < 5; i++) slant(x, r, z, r * 1.432, r * .111, width + .077, i * 36, c);
        cyl(x, r, z, .144, width + .126, 2, RUBBER);
        fixed();
    }

    void bike() {
        int c = paint;
        if (id == 89) {
            track(1.041, 2.239, .452, .785, DARK);
            for (int s : SIGNS) {
                soft(-1.424, .153, s * .717, 2.064, .179, .227, RUBBER);
                beam(-1.374, .233, -.731, .777, s * .717, .187, .129, METAL);
            }
        } else {
            double r = id == 75 ? .276 : .607;
            rim(-1.36, r, 0, id == 72 ? .134 : .295, STEEL);
            rim(1.36, r, 0, id == 72 ? .134 : .295, STEEL);
        }
        if (id == 72) {
            beam(-.93, 1.56, 0, .633, 0, .136, .147, c);
            beam(-.93, 1.56, .661, 1.583, 0, .125, .149, c);
            beam(.658, 1.633, .009, .632, 0, .144, .142, c);
            beam(0, .633, 1.36, .607, 0, .119, .142, c);
            beam(.622, 1.61, 1.36, .607, 0, .122, .132, c);
            cyl(0, .633, 0, .22, .366, 2, RUBBER);
            slant(.01, .626, .233, .59, .072, .063, 37, DARK);
            soft(.269, .803, .322, .231, .053, .177, DARK);
        } else if (id == 75) {
            soft(.126, .317, 0, 2.426, .133, .677, c);
        } else {
            soft(.096, .719, 0, 2.119, .353, .533, DARK);
            beam(.86, 1.143, 1.36, .613, 0, .155, .184, STEEL);
            egg(.085, .96, 0, .856, .481, .467, c);
            slant(.881, 1.212, 0, 1.216, .28, .625, 11, c);
            slant(-.934, 1.363, 0, .386, .945, .652, 22, c);
            cyl(-1.129, 1.616, 0, .218, .276, 0, MILK);
            cyl(-1.284, 1.616, 0, .162, .087, 0, GOLD);
            if (id == 23 || id == 73) {
                for (int s : SIGNS) soft(1.033, .938, .39 * s, .774, .733, .344, id == 23 ? MILK : c);
                if (id == 23)
                    beacon(1.299, 1.45, -.365, BLUE);
            }
            if (id == 79) {
                rim(.432, .488, 1.906, .269, MILK);
                soft(.107, .581, 1.249, 2.184, .45, 1.057, c);
                soft(.856, .979, 1.249, .327, .828, .884, WOOD);
                egg(-.65, .883, 1.249, .54, .41, .53, c);
                soft(.124, .491, .609, .398, .106, 1.216, STEEL);
            }
        }
        beam(-1.36, id == 75 ? .281 : .607, -.841, 2.139, 0, .113, .143, id == 75 ? c : STEEL);
        cyl(-.841, 2.139, 0, .072, 1.115, 2, DARK);
        if (id != 75) {
            double y = id == 72 ? 1.758 : 1.394;
            soft(.651, y, 0, id == 72 ? .607 : 1.384, .194, .591, TIRE);
        }
    }

    void sport() {
        int c = paint;
        if (id == 92) {
            soft(0, 1.159, 0, 3.287, .72, 1.788, c);
            for (int i = -1; i <= 1; i++) {
                axle(i * 1.519, .545, 1.135, .39, STEEL);
                for (int s : SIGNS) beam(i * 1.497, .563, .87 * i, 1.114, s * .994, .15, .148, METAL);
            }
            cyl(-.964, 1.977, 0, .095, 1.103, 1, METAL);
            soft(-1.021, 2.511, 0, .459, .372, .946, MILK);
            for (int s : SIGNS) cyl(-1.277, 2.532, s * .236, .16, .086, 0, DARK);
            soft(.56, 1.684, 0, 1.796, .124, 2.664, BLUE);
            for (int i = -2; i <= 2; i++) box(.563, 1.753, i * .511, 1.799, .023, .04, METAL);
            return;
        }
        if (id == 91) {
            track(.036, 4.28, .846, .937, DARK);
            cab(-.808, 1.052, 2.324, 1.881, 1.571, c, MILK);
            boxBody(1.188, 1.733, 1.742, 1.438, c);
            windows(1.183, 1.866, 1.407, .895, 2, .676);
            beacon(-.884, 2.764, 0, AMBER);
            return;
        }
        boolean high = id == 76;
        double y = high ? .872 : .57;
        soft(0, y, 0, 3.61, .409, 1.246, c);
        for (int s : SIGNS) {
            soft(.187, y + .016, s * .728, 1.689, .33, .41, c);
            soft(.469, y + .233, s * .616, 1.384, .149, .223, MILK);
        }
        soft(-1.111, y + .216, 0, 1.311, .287, .757, c);
        axle(-1.269, high ? .646 : .42, 1.008, .464, TIRE);
        axle(1.281, high ? .646 : .488, 1.008, .478, TIRE);
        soft(.736, y + .46, 0, .272, .772, .869, DARK);
        soft(.342, y + .184, 0, 1.007, .188, .787, TIRE);
        slant(-.23, y + .47, 0, .096, .511, .108, -25, STEEL);
        cyl(-.115, y + .734, 0, .078, .833, 2, DARK);
        if (!high) {
            soft(-1.933, .375, 0, .451, .151, 2.071, c);
            if (id == 77) {
                for (int s : SIGNS) soft(1.692, 1.085, s * .54, .141, .747, .12, RUBBER);
                soft(1.752, 1.463, 0, .571, .148, 2.15, c);
            }
        } else {
            lights(-1.751, .995, .463, false);
            soft(1.284, 1.038, 0, 1.061, .209, 2.544, c);
        }
    }

    void store() {
        int c = paint;
        truck(c, false);
        boxBody(.708, 1.721, 2.82, 1.59, c);
        if (id == 86) {
            for (int s : SIGNS) {
                cone(.811, 2.853, s * .476, .584, .138, 1.397, 0, MILK);
                cyl(.089, 2.853, s * .476, .532, .064, 0, DARK);
                cyl(.017, 2.853, s * .476, .174, .21, 0, AMBER);
            }
            return;
        }
        for (int s : SIGNS) {
            soft(.732, 1.861, s * .909, 2.263, 1.007, .091, GLASS);
            soft(.728, 1.418, s * 1.115, 2.511, .147, .594, MILK);
            for (int j = -4; j <= 4; j++) {
                int col = j % 2 == 0 ? c : MILK;
                turn(0, s * 19, .71 + j * .283, 2.382, s * 1.155);
                soft(.71 + j * .283, 2.382, s * 1.155, .291, .148, .97, col);
                reset();
                egg(.71 + j * .283, 2.188, s * 1.61, .143, .149, .072, col);
            }
            for (int i = -2; i <= 2; i++) {
                int k = new int[] {RED, GOLD, MINT, ROSE, MILK}[i + 2];
                double x = .737 + i * .443;
                if (id == 85) {
                    cone(x, 1.62, s * 1.222, .114, .184, .259, 1, WOOD);
                    ball(x, 1.848, s * 1.222, .189, k);
                    ball(x - .11, 1.885, s * 1.333, .091, AMBER);
                } else if (id == 82)
                    ball(x, 1.659, s * 1.224, .186, k);
                else if (id == 81)
                    egg(x, 1.63, s * 1.151, .197, .133, .227, BREAD);
                else
                    cone(x, 1.605, s * 1.142, .097, .134, .232, 1, k);
            }
        }
        if (id == 80) {
            cone(.647, 2.934, 0, .119, .398, .929, 1, BREAD);
            ball(.647, 3.563, 0, .493, ROSE);
            ball(.609, 3.961, 0, .29, MILK);
            ball(.631, 4.182, 0, .135, RED);
        } else if (id == 83) {
            cone(.688, 2.973, 0, .357, .504, .896, 1, MILK);
            cyl(.688, 3.431, 0, .482, .039, 1, WOOD);
            cyl(1.206, 3.046, 0, .312, .149, 2, MILK);
            cyl(1.206, 3.046, 0, .198, .184, 2, WOOD);
        } else if (id == 81) {
            egg(.673, 2.937, 0, 1.026, .457, .49, BREAD);
            for (int i = -1; i <= 1; i++) slant(.663 + i * .412, 3.243, .188, .093, .123, .51, 32, MILK);
        } else {
            ball(.684, 2.914, 0, .54, id == 82 ? RED : ROSE);
            slant(.91, 3.382, 0, .58, .177, .326, 28, GREEN);
            if (id == 85)
                for (int i = 0; i < 6; i++) {
                    double a = i * Math.PI / 3;
                    ball(.684 + .521 * Math.cos(a), 2.947 + .521 * Math.sin(a), .112, .288, MILK);
                }
        }
    }
}
