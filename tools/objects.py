"""离线物件拟音。以程序生成的点击声、受阻尼的物体与随机接触噪声合成。"""
import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal


ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "islands/common/audio"
REPORT = ROOT / ".cache/foley"
SR = 44100
# 曲线为单次动作时长、补静音测量的整段目标响度。重复操作比单次确认更轻。
OBJECTS = {
    "brush": ("湿画笔", .205, -31.0),
    "chalk": ("蜡笔", .183, -31.0),
    "erase": ("橡皮擦", .235, -30.5),
    "stamp": ("印章落纸", .206, -27.5),
    "page": ("画册翻页", .354, -28.0),
    "paper": ("纸偶折动", .242, -29.0),
    "mix": ("颜料搅拌", .426, -27.0),
    "peel": ("贴纸揭贴", .285, -29.0),
    "block": ("积木拼合", .184, -27.5),
    "roll": ("滚珠过木轨", .452, -29.5),
    "basket": ("果子落篮", .298, -28.0),
    "scale": ("砝码上秤", .316, -28.5),
    "coin": ("投币", .234, -29.0),
    "bubble": ("泡泡破裂", .166, -28.5),
    "splash": ("水花", .398, -28.0),
    "door": ("推木门", .473, -27.0),
    "cloth": ("套衣", .315, -29.0),
    "pour": ("浇水", .556, -28.5),
    "toy": ("发条开动", .426, -28.0),
    "tidy": ("收进玩具盒", .360, -28.0),
    "wing": ("蜻蜓振翅", .419, -29.5),
    "snip": ("剪刀裁纸", .201, -29.0),
}


def seconds(d):
    return max(1, int(round(SR * d)))


def unit_rms(signal_):
    return signal_ / max(1e-10, np.sqrt(np.mean(signal_ ** 2)))


def filtered(x, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, hi], btype="bandpass", fs=SR, output="sos"), x)


def envelope(t, attack, release):
    front = np.sin(np.clip(t / attack, 0, 1) * np.pi / 2) ** 2
    rear = np.sin(np.clip((t[-1] - t) / release, 0, 1) * np.pi / 2) ** 2
    return front * rear


def source(name):
    """保留点击短瞬态，去掉触发前的空隙和录音底声。"""
    x, sr = sf.read(AUDIO / (name + ".ogg"))
    start = max(0, np.flatnonzero(abs(x) > .075)[0] - round(.002 * sr))
    x = x[start:start + round(.043 * sr)]
    t = np.arange(len(x)) / sr
    x *= envelope(t, .0013, .013)
    return x, sr


CLICKS = {name: source(name) for name in ["tap", "pop", "snap", "soft"]}


class Space:
    def __init__(self, name):
        self.rng = np.random.default_rng(int.from_bytes(name.encode(), "little"))
        self.data = np.zeros((seconds(OBJECTS[name][1]), 2))

    def add(self, at, x, energy, pan=0., travel=0.):
        """以同一声源形成很窄的立体声像，平板单扬声器也能听见完整声音。"""
        i = seconds(at)
        x = x[:max(0, len(self.data) - i)]
        if not len(x):
            return
        p = np.clip(np.linspace(pan, pan + travel, len(x)), -.45, .45)
        self.data[i:i + len(x)] += energy * x[:, None] * np.sqrt(np.array([1 - p, 1 + p]).T)

    def contact(self, at, key, energy, speed=1., pan=0.):
        x, sr = CLICKS[key]
        q = np.arange(0., len(x) - 1., sr * speed / SR)
        wave = np.interp(q, np.arange(len(x)), x)
        # 单独压低原录音峰头，作为接触面的小幅瞬态，避免短促刺耳。
        self.add(at, np.tanh(wave * 3.5) * 1.7, energy, pan)

    def dust(self, at, length, energy, lo, hi, pan=0., travel=0., rough=.20, attack=.22, release=.33):
        """不同尺度的随机起伏模拟笔尖纤维、纸纹、衣料和空气。"""
        t = np.arange(seconds(length)) / SR
        x = filtered(self.rng.normal(size=len(t)), lo, hi)
        a = self.rng.uniform(1. - rough, 1. + rough, max(5, int(length * 105)))
        texture = np.interp(t, np.linspace(0., length, len(a)), a)
        wave = unit_rms(x) * texture * envelope(t, length * attack, length * release)
        self.add(at, wave, energy, pan, travel)

    def knock(self, at, strength, center, decay, pan=0., hardness=.4):
        """接触噪声激发不等距的多个宽频模态，迅速耗散，不保持音高。"""
        t = np.arange(seconds(decay * 5.1)) / SR
        x = np.zeros(len(t))
        for f, relative in ((1., .82), (1.58, .42), (2.67, .21), (4.53, .11)):
            freq = min(14800., center * f * self.rng.uniform(.95, 1.05))
            lo = max(90., freq * (.69 + .18 * hardness))
            hi = min(18000., freq * (1.39 - .20 * hardness))
            mass = unit_rms(filtered(self.rng.normal(size=len(t)), lo, hi))
            x += relative * mass * np.exp(-t * (1 + .11 * f) / decay)
        self.add(at, x * envelope(t, .0036 - .0024 * hardness, .005), strength, pan)
        self.dust(at, .012 + .008 * (1 - hardness), strength * (.1 + .31 * hardness),
                  1500, 3500 + 4300 * hardness, pan, attack=.14, release=.78)

    def shell(self, at, strength, center, decay, pan=0.):
        """单次接触激发木腔或金属壳的短暂不谐共振。受力瞬间使用随机脉冲。"""
        span = seconds(decay * 4.5)
        times = np.arange(span) / SR
        pressure = np.zeros(span)
        pressure[:seconds(.00064)] = self.rng.normal(size=seconds(.00064))
        wave = np.zeros(span)
        for form, weight in ((1., 1.), (1.31, .55), (1.93, .73), (2.68, .25), (3.91, .19)):
            f = min(center * form * self.rng.uniform(.977, 1.023), 9200)
            # 随材料耗散控制通带宽度，使高频比低频更早退去。
            width = (form + .64) / (6.2 * decay)
            z = filtered(pressure, max(160, f - width), f + width)
            wave += z / max(1e-8, max(abs(z))) * weight
        self.add(at, wave * strength * envelope(times, .0015, decay * 1.4), 1., pan)

    def glob(self, at, strength, size=1., pan=0.):
        """气泡挤压破裂时空腔缩小。只用短暂的流体脉冲，避免反复鸣响。"""
        life = .053 * np.sqrt(size)
        t = np.arange(seconds(life)) / SR
        freq = 640 * (1. - .72 * np.exp(-t / (life * .27))) / size
        freq *= self.rng.uniform(.87, 1.14)
        slope = np.cumsum(2 * np.pi * freq / SR)
        wave = np.sin(slope) * envelope(t, .004, life * .68) * np.exp(-t / (life * .58))
        self.add(at, wave, strength, pan)
        self.dust(at, life * .64, strength * .092, 740, 2900, pan, rough=.61, attack=.07, release=.75)

    def beads(self, start, duration, count, energy, lo=.33, hi=1.3, sweep=.22):
        for j in range(count):
            phase = (j + self.rng.uniform(0, .84)) / count
            gain = .27 + .73 * np.sin(phase * np.pi)
            self.glob(start + phase * duration, energy * gain * self.rng.uniform(.38, 1.1),
                      self.rng.uniform(lo, hi), (phase - .5) * sweep + self.rng.uniform(-.10, .10))

    def grain(self, start, length, count, energy, lo, hi, sweep=.18):
        """随机短纤维断开或物体细碎接触。"""
        for j in range(count):
            phase = (j + self.rng.random()) / count
            gain = self.rng.uniform(.28, 1.1) * (.4 + np.sin(np.pi * phase))
            self.dust(start + phase * length, self.rng.uniform(.003, .014), energy * gain,
                      lo, hi, (phase - .5) * sweep, attack=.12, release=.79)

    def finish(self):
        x = self.data
        # 在同一间小木屋里，左右两面墙分别有轻微的反射；留足结尾静音供短触摸音效衔接。
        y = x.copy()
        reflected = signal.sosfilt(signal.butter(2, 4200, fs=SR, output="sos"), x, axis=0)
        for delay, gain in ((.0073, .105), (.0137, .075), (.0243, .05), (.0393, .027)):
            lag = seconds(delay)
            y[lag:] += reflected[:-lag, ::-1] * gain
        y = signal.sosfilt(signal.butter(2, [128, 9600], btype="bandpass", fs=SR, output="sos"), y, axis=0)
        y = np.tanh(y / np.quantile(abs(y), .997) * .72)
        y *= envelope(np.arange(len(y)) / SR, .002, .032)[:, None]
        y[-seconds(.009):] = 0
        return y * .5


def perform(name):
    a = Space(name)
    if name == "brush":
        a.dust(.006, .163, .68, 335, 1550, -.09, .18, .31, .21, .57)
        a.dust(.015, .154, .53, 1010, 3720, -.08, .16, .26, .46, .55)
        a.grain(.022, .090, 21, .14, 1600, 4800)
        a.contact(.005, "soft", .21, .88)
        a.glob(.008, .33, 1.18)
    elif name == "chalk":
        a.dust(.004, .142, .59, 690, 2700, -.08, .20, .73, .08, .40)
        a.dust(.016, .131, .24, 3100, 6500, -.07, .20, .80)
        a.grain(.008, .116, 42, .53, 2100, 5550)
        a.knock(.005, .51, 568, .006)
    elif name == "erase":
        a.dust(.005, .094, .91, 310, 1450, -.11, .22, .51)
        a.dust(.100, .094, .80, 280, 1220, .11, -.22, .59)
        a.grain(.010, .164, 32, .28, 730, 3200)
    elif name == "stamp":
        a.contact(.009, "snap", .55, .80)
        a.knock(.006, 1.24, 292, .038, hardness=.18)
        a.shell(.007, .69, 285, .016)
        a.dust(.006, .070, .46, 174, 1260, attack=.08, release=.76)
        a.contact(.087, "soft", .36, .92, .05)
        a.dust(.075, .091, .16, 1100, 4700)
    elif name == "page":
        a.grain(.009, .046, 7, .42, 1800, 6900)
        a.dust(.010, .264, .34, 730, 3110, -.2, .39, .37, .53, .45)
        a.dust(.055, .185, .63, 216, 760, -.13, .28, .37, .44, .53)
        a.grain(.077, .160, 24, .22, 2200, 6500, .37)
        a.knock(.223, .62, 325, .022, .17, .12)
        a.dust(.216, .093, .35, 860, 4200, .19, attack=.06, release=.8)
    elif name == "paper":
        a.knock(.005, .68, 742, .012, -.07)
        a.grain(.005, .042, 13, .72, 2100, 6900)
        a.dust(.019, .122, .54, 510, 2050, -.12, .21, .78)
        a.grain(.100, .076, 20, .58, 1380, 4700, -.24)
        a.knock(.145, .41, 577, .013, .08)
    elif name == "mix":
        a.contact(.004, "pop", .28, .74)
        a.glob(.016, .91, 1.48, -.08)
        a.dust(.033, .288, .18, 215, 1410, -.12, .29, .63)
        a.beads(.036, .148, 21, .57, .46, 1.34)
        a.beads(.192, .139, 15, .64, .59, 1.53, -.23)
        a.glob(.304, .58, 1.20, .02)
    elif name == "peel":
        a.grain(.007, .164, 42, .59, 1300, 5900)
        a.dust(.005, .163, .43, 720, 2900, -.10, .22, .83, .67, .16)
        a.contact(.167, "pop", .54, 1.05)
        a.knock(.176, .60, 434, .013, .02)
        a.dust(.182, .071, .25, 640, 3500)
    elif name == "block":
        a.contact(.003, "tap", .31, .85)
        a.knock(.004, .74, 736, .017, -.06, .74)
        a.knock(.042, .73, 475, .024, .08, .57)
        a.shell(.043, .93, 679, .017, .08)
        a.shell(.006, .47, 868, .008, -.06)
        a.contact(.043, "snap", .33, .90, .06)
        a.knock(.097, .26, 867, .008, .06)
    elif name == "roll":
        a.knock(.006, .59, 520, .021, -.20)
        a.dust(.008, .360, .085, 245, 570, -.19, .39, .36, .16, .34)
        a.grain(.014, .317, 51, .056, 660, 1570, .39)
        for j in range(14):
            phase = j / 14
            t = .016 + .314 * (1.34 * phase - .34 * phase ** 2)
            a.shell(t, a.rng.uniform(.14, .36), a.rng.uniform(441, 555), .008, -.2 + .4 * phase)
            a.knock(t, .14, 575, .007, -.2 + .4 * phase)
        a.knock(.343, .54, 386, .023, .18)
        a.shell(.343, .57, 496, .021, .18)
        a.knock(.376, .25, 681, .009, .18)
    elif name == "basket":
        a.dust(.005, .096, .30, 540, 2800, -.1, .19)
        a.grain(.019, .120, 22, .17, 1250, 4940)
        a.knock(.048, .95, 253, .046, .01, .12)
        a.shell(.049, .64, 342, .022, .03)
        a.contact(.046, "soft", .41, .7)
        a.knock(.135, .41, 389, .019, .04, .29)
        a.dust(.120, .119, .15, 370, 2200, rough=.64)
    elif name == "scale":
        a.knock(.006, 1.28, 473, .031, -.07)
        a.contact(.006, "tap", .45, .82)
        a.shell(.010, .72, 1232, .052, -.07)
        a.knock(.014, .32, 1522, .019, -.07, .82)
        a.knock(.097, .45, 854, .024, .09, .83)
        a.shell(.098, .18, 1228, .021, .09)
        a.dust(.072, .127, .11, 470, 1210, -.05, .14, .75)
        a.knock(.183, .24, 691, .018, .08)
    elif name == "coin":
        a.contact(.004, "tap", .63, 1.16)
        a.shell(.006, .81, 1798, .029, -.06)
        a.knock(.005, .62, 1580, .020, -.06, .99)
        a.knock(.007, .48, 3270, .029, -.06, .95)
        a.shell(.052, .53, 1989, .024, .03)
        a.knock(.051, .51, 1240, .013, .03, .95)
        a.shell(.084, .23, 1880, .013, .08)
        a.knock(.080, .32, 2160, .016, .08, .94)
        a.knock(.103, .54, 450, .019, .08)
        a.knock(.132, .28, 1440, .012, .09, .87)
    elif name == "bubble":
        a.contact(.004, "pop", .46, 1.06)
        a.glob(.006, 1.4, .82)
        a.beads(.020, .046, 5, .46, .26, .54)
        a.dust(.015, .074, .12, 1300, 6200, rough=.54)
    elif name == "splash":
        a.dust(.006, .119, .36, 167, 1480, attack=.09, release=.68)
        a.dust(.010, .258, .24, 1020, 6900, -.13, .25, .66, .16, .72)
        a.beads(.012, .107, 32, .41, .38, 1.7, .59)
        a.beads(.075, .185, 22, .37, .3, .73, -.54)
        a.glob(.245, .30, .79, -.08)
        a.glob(.301, .22, .41, .16)
    elif name == "door":
        a.contact(.004, "snap", .49, .87, -.1)
        a.knock(.005, .75, 608, .019, -.1, .73)
        a.knock(.038, .69, 306, .028, -.1, .22)
        a.dust(.033, .302, .12, 163, 790, -.16, .27, .6)
        for j in range(25):
            p = j / 25
            a.shell(.076 + .214 * p ** 1.23, .23 * np.sin(np.pi * p), 486 - 140*p + a.rng.normal()*16,
                    .008, -.12 + .23 * p)
        a.knock(.302, .69, 232, .036, .14, .11)
        a.shell(.303, .57, 277, .029, .14)
        a.dust(.279, .112, .15, 280, 1020)
    elif name == "cloth":
        a.dust(.006, .231, .62, 285, 1130, -.11, .21, .59, .35, .48)
        a.dust(.018, .192, .47, 965, 3590, -.13, .25, .64, .32, .38)
        a.dust(.150, .119, .44, 540, 2120, .12, -.15, .41, .24, .65)
        a.contact(.202, "soft", .24, .71)
    elif name == "pour":
        a.glob(.005, .72, 1.62, -.08)
        a.dust(.012, .393, .16, 300, 2480, -.08, .2, .49)
        a.beads(.026, .359, 60, .45, .45, 1.49)
        a.beads(.081, .288, 34, .29, .28, .63)
        a.glob(.405, .54, 1.02, .06)
        a.glob(.461, .40, .49, .14)
    elif name == "toy":
        a.knock(.006, .81, 820, .018, -.11, .69)
        a.contact(.005, "snap", .44, .92)
        a.dust(.017, .304, .10, 436, 1530, -.09, .26)
        for j in range(13):
            p = j / 13
            t = .041 + .287 * (1.58 * p - .58 * p * p)
            a.shell(t, a.rng.uniform(.12, .31), a.rng.uniform(895, 1035), .006, -.09 + .26 * p)
            a.knock(t, a.rng.uniform(.26, .54), a.rng.uniform(760, 1080),
                    .0052, -.09 + .26 * p, .73)
        a.knock(.341, .50, 475, .013, .14)
    elif name == "tidy":
        a.dust(.008, .182, .35, 220, 1250, -.18, .24, .64)
        a.grain(.018, .081, 18, .16, 1350, 3100)
        a.knock(.142, .91, 395, .028, .07, .34)
        a.knock(.176, .46, 810, .016, .03, .54)
        a.knock(.228, .68, 238, .026, .01, .12)
        a.contact(.228, "snap", .46, .70)
    elif name == "wing":
        # 振翅是密集的短空气脉冲。随机抖动避免出现像电机一样的稳定鸣声。
        t = .004
        while t < .341:
            phase = t / .341
            air = .24 + .76 * np.sin(phase * np.pi)
            side = -.22 + .41 * phase
            a.dust(t, .037, .52 * air, 360, 1520, side, rough=.19)
            a.dust(t + .018, .024, .24 * air, 1410, 3540, side + .08, rough=.24)
            t += a.rng.uniform(.041, .062)
        a.dust(.008, .355, .19, 340, 1040, -.19, .40)
    elif name == "snip":
        a.knock(.006, .45, 1150, .011, -.03, .76)
        a.dust(.014, .099, .60, 1500, 5690, -.1, .20, .53, .59, .29)
        a.grain(.019, .083, 14, .56, 1910, 6400)
        a.knock(.099, 1.09, 1260, .013, .08, .81)
        a.contact(.101, "tap", .64, 1.18)
    else:
        raise ValueError(name)
    return a.finish()


def meter(wave):
    """短于门限窗口的物件补静音到一秒，仅供测量，成品不附加此段静音。"""
    result = subprocess.run(["ffmpeg", "-nostats", "-hide_banner", "-f", "f32le",
        "-ar", str(SR), "-ac", "2", "-i", "-", "-af",
        "apad=whole_dur=1.0,loudnorm=I=-24:TP=-5:LRA=7:print_format=json",
        "-f", "null", "-"], input=wave.astype("<f4").tobytes(), capture_output=True, check=True)
    data = json.loads(re.search(r'\{[^{}]*"input_i"[^{}]*\}', result.stderr.decode()).group())
    return float(data["input_i"]), float(data["input_tp"])


def db(amplitude):
    return round(float(20 * np.log10(max(amplitude, 1e-9))), 2)


def verify(path):
    y, rate = sf.read(path)
    level, peak = meter(y)
    label, length, target = OBJECTS[path.stem]
    tail = db(np.max(abs(y[-seconds(.005):])))
    start = db(np.max(abs(y[0])))
    corr = round(float(np.corrcoef(y.T)[0, 1]), 3)
    props = sf.info(path)
    assert props.format == "OGG" and props.subtype == "VORBIS"
    assert y.ndim == 2 and y.shape[1] == 2 and rate == SR
    assert len(y) == seconds(length) and np.isfinite(y).all()
    assert peak <= -5.0 and abs(target - level) <= 1.5, (label, level, peak)
    assert tail <= -53. and start <= -53. and corr > .76, (label, tail, start, corr)
    return {"名称": label, "秒数": round(len(y) / rate, 3), "综合响度LUFS": level,
            "真峰dBTP": peak, "首样本dBFS": start, "末5毫秒峰值dBFS": tail,
            "左右相关系数": corr, "摘要": hashlib.sha256(path.read_bytes()).hexdigest()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--install", action="store_true", help="写入工程。默认只对验证区的试听版操作。")
    parser.add_argument("--verify", action="store_true", help="只核对工程中的音效")
    args = parser.parse_args()
    REPORT.mkdir(exist_ok=True, parents=True)
    out = AUDIO / "objects" if args.verify else REPORT / "试听"
    out.mkdir(exist_ok=True, parents=True)
    table = {}
    for key, (_, length, target) in OBJECTS.items():
        path = out / (key + ".ogg")
        if not args.verify:
            x = perform(key)
            level, peak = meter(x)
            gain = min(target - level, -5.55 - peak)
            sf.write(path, x * 10 ** (gain / 20), SR, format="OGG", subtype="VORBIS")
        row = verify(path)
        table[key] = row
        print(f"{key:8} {length:.3f} {row['综合响度LUFS']:6.2f} LUFS {row['真峰dBTP']:6.2f} dBTP "
              f"tail {row['末5毫秒峰值dBFS']:7.2f} dBFS ρ {row['左右相关系数']:.3f}", flush=True)
    if args.install and not args.verify:
        destination = AUDIO / "objects"
        destination.mkdir(exist_ok=True)
        for key in table:
            name = key + ".ogg"
            (destination / name).write_bytes((out / name).read_bytes())
    if args.verify:
        assert set(OBJECTS) == {p.stem for p in out.glob("*.ogg")}
        # 每秒试听一个物件，使用已解码的原声，不二次归一化或变调。
        preview = np.zeros((len(table) * SR, 2))
        for i, key in enumerate(table):
            audio, _ = sf.read(out / (key + ".ogg"))
            start = i * SR + seconds(.12)
            preview[start:start + len(audio)] = audio
        sf.write(REPORT / "按秒试听.flac", preview, SR, subtype="PCM_16")
    report = {"音频格式": "Ogg Vorbis", "采样率": SR, "声道": 2,
              "响度口径": "只在测量时补静音到1秒，限制短音效的单次总能量。", "物件": table}
    filename = "物件核验.json" if args.install or args.verify else "试听核验.json"
    (REPORT / filename).write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
