"""用图鉴原尺寸透明度计算轮廓交并比，把不同难度的筛选表写入独立 Java 类。"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[1] / "app/src/main"
target = root / "java/cn/windfleet/island/Contours.java"
names = [s.split("|")[0] for s in (root / "assets/fleet.txt").read_text().splitlines()]
assert len(names) == 96
limits = (.78, .82, .85)
masks = []
rows = []
ratios = np.zeros((len(names), len(names)))
for i, name in enumerate(names):
    with Image.open(root / f"assets/vehicles/{i}.webp") as image:
        mask = np.asarray(image.getchannel("A")) >= 128
    row = []
    for j, prev in enumerate(masks):
        score = np.count_nonzero(prev & mask) / np.count_nonzero(prev | mask)
        ratios[i, j] = score
        row.append(str(sum(score > limit for limit in limits)))
    rows.append('        "' + ''.join(row) + '", // ' + name)
    masks.append(mask)

data = """package cn.windfleet.island;

/** 由 tools/contours.py 从透明图鉴生成。换模型、视角或裁剪范围后，随缩略图一起更新。 */
final class Contours {
    // 下三角表的每行代表一辆车，每列代表排在它前面的车。数值为允许同题出现的最低难度。
    // 0 表示无额外限制，1、2 分别表示成长中段和挑战档，3 表示三档均排除。
    private static final String[] MIN_TIER = {
""" + "\n".join(rows) + """
    };

    static boolean distinct(int a, int b, int difficulty) {
        if (a == b)
            return false;
        return MIN_TIER[Math.max(a, b)].charAt(Math.min(a, b)) - '0' <= difficulty;
    }
}
"""
if "--check" in sys.argv:
    assert target.read_text() == data, "图鉴已变化，需先运行 tools/contours.py 更新"
else:
    target.write_text(data)
print("已核对 96 个车型的 4,560 对全分辨率剪影")
for d, limit in enumerate(limits):
    print(f"难度 {d}，轮廓交并比超过 {limit:.0%} 的 {np.count_nonzero(ratios>limit)} 对不会同题出现")
