"""从噪声、摩擦和单次冲击生成交互反馈与环境声，不依赖任何录音素材。"""
from pathlib import Path
import hashlib
import shutil

import numpy as np
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[1]
SR = 24000
TAU = np.pi * 2
DURATIONS = {
    'press': .118, 'turn': .24, 'win': .47, 'oops': .245, 'cheer': .55, 'roll': .52,
    'swish': .30, 'collect': .218, 'sticker': .265, 'paint': .32, 'dig': .48, 'boat': .62,
    'air': .62, 'water': .47, 'pedal': .48, 'rotor': .60, 'train': .57
}
LOOPS = {
    'roadLoop': (112, 560, 19), 'railLoop': (155, 1120, 14),
    'seaLoop': (320, 2400, 2), 'skyLoop': (130, 720, 3),
    'paint': (225, 1800, 6), 'english': (360, 1980, 8),
    'math': (148, 960, 4), 'garden': (190, 1240, 5)
}


def source(name, seconds):
    seed = int.from_bytes(hashlib.sha256(name.encode()).digest()[:8], 'little')
    return np.random.default_rng(seed), np.arange(round(seconds * SR)) / SR


def noise(rng, length, lo, hi):
    # 从前一周期末尾开始滤波，循环接缝保留同一段空气的相关性。
    raw = rng.normal(size=length)
    sos = signal.butter(2, [lo, hi], btype='bandpass', fs=SR, output='sos')
    x = signal.sosfilt(sos, np.concatenate([raw[-1024:], raw]))[-length:]
    return x / max(1e-5, np.std(x))


def fade(t, front, back):
    edge = np.minimum(t / front, (t[-1]-t) / back)
    return np.sin(np.clip(edge, 0, 1) * np.pi/2) ** 2


def bump(t, delay, pitch, duration):
    # 小物件的受阻尼瞬态。频率随接触面积变化，末端靠物体本身的衰减收声。
    u = np.maximum(0., t-delay)
    weight = np.exp(-u * 6 / duration)
    phase = TAU * pitch * u * (1 + .63 * np.exp(-u*65))
    return (np.sin(phase) + .24*np.sin(phase*2.53)) * weight * np.minimum(u/.0013, 1)


def push(name, kind, length):
    rng, t = source(name, length)
    f = rng.uniform(.925, 1.085)
    if kind in ('tap', 'pop', 'soft', 'snap', 'press', 'win', 'oops', 'collect', 'sticker'):
        pitch = {'tap': 560, 'pop': 810, 'snap': 1020, 'soft': 395, 'press': 680,
                 'win': 890, 'oops': 262, 'collect': 685, 'sticker': 610}[kind]
        x = bump(t, 0., pitch*f, min(.178, length))
        x += .16 * noise(rng, len(t), 780, 4500) * np.exp(-t*104)
        if kind in ('snap', 'sticker'):
            x += .45*bump(t, .032, 541*f, .08)
        if kind == 'win':
            # 一捧小珠子散开，落地间隔逐渐拉长。
            for dt in (.045, .063, .090, .128, .19, .272, .355):
                x += .43*bump(t, dt, rng.uniform(760, 1520), .12)
        if kind == 'oops':
            x += .47*bump(t, .097, pitch*f*.81, .15)
        return x * fade(t, .0015, .026)
    if kind in ('turn', 'swish', 'air', 'paint', 'cheer'):
        lo, hi = {'turn': (995, 3200), 'swish': (370, 2350), 'air': (165, 1200),
                  'paint': (670, 5300), 'cheer': (550, 4250)}[kind]
        x = noise(rng, len(t), lo*f, hi*f)
        if kind == 'cheer':
            for hit in rng.uniform(.01, length-.08, 15):
                x += noise(rng, len(t), 660, 2630) * 3*np.exp(-np.abs(t-hit)*80)
        elif kind in ('turn', 'paint'):
            x += 3.5 * bump(t, .015, 390*f, .100)
        return x * fade(t, length*.42, length*.57)
    if kind in ('water', 'boat'):
        x = noise(rng, len(t), 480, 2600)*.23
        for dt in rng.uniform(0, length, 45):
            x += bump(t, dt, rng.uniform(420, 2010), rng.uniform(.025, .094))
    else:
        # 轮轴、链条和履带以不同的接触间隔产生起伏，速度轻微变化。
        rate = {'roll': 28, 'dig': 13, 'pedal': 22, 'rotor': 18, 'train': 5}[kind] * f
        x = noise(rng, len(t), 100, 550) * (.21 + np.sin((t+t*t*.21)*TAU*rate)**4)
        for dt in np.arange(.017, length, 1/rate):
            x += 1.8 * bump(t, dt, rng.uniform(160, 330), .073)
            if kind == 'train':
                x += 1.3 * bump(t, dt+.049, 285*f, .087)
            if kind == 'pedal':
                x += 2.1 * bump(t, dt+.009, 820*f, .028)
    return x * fade(t, .047, .16)


def landscape(name):
    """循环风、树叶、远处水流和车轮声。整数周期的调制避免硬切。"""
    lo, hi, pulses = LOOPS[name]
    length = 4 if name.endswith('Loop') else 32
    rng, t = source(name, length)
    phase = TAU * t/length
    gust = .66 + .18*np.cos(phase*pulses) + .12*np.cos(phase*(pulses+1)+.83)
    x = noise(rng, len(t), lo, hi) * gust + .52*noise(rng, len(t), 90, 315)
    x += .18*noise(rng, len(t), 1000, 6230)*(1.3-leaf_wave(phase))
    if name in ('seaLoop', 'garden', 'english'):
        for start in rng.uniform(.15, length-.16, length*3):
            j = int(start*SR)
            count = int(.12*SR)
            x[j:j+count] += 1.45*bump(t[:count], 0., rng.uniform(613, 1835), .079)
    if name == 'railLoop':
        for start in np.arange(.08, length, .4):
            x += 2.6*bump(t, start, 132, .12) + 1.94*bump(t, start+.052, 172, .096)
    return x


def leaf_wave(phase):
    return .57*np.sin(phase*3+.4) + .28*np.sin(phase*7-.2)


def write(path, x, target):
    path.parent.mkdir(exist_ok=True, parents=True)
    gain = min(target / np.sqrt(np.mean(x**2)), .71/np.max(np.abs(x)))
    sf.write(path, x*gain, SR, format='OGG', subtype='VORBIS', compression_level=.64)
    samples, rate = sf.read(path)
    assert len(x) == len(samples) and rate == SR and np.isfinite(samples).all()
    assert .09 < np.max(np.abs(samples)) < .91, path


def main():
    common = ROOT / 'islands/common/audio'
    post = ROOT / 'post/audio'
    post.mkdir(parents=True, exist_ok=True)
    fleet = ROOT / 'fleet/app/src/main/assets/sfx'
    for key in ('tap', 'soft', 'pop', 'snap'):
        path = common / (key + '.ogg')
        write(path, push(key, key, .157), .086)
        shutil.copyfile(path, post / path.name)
    for group, length in DURATIONS.items():
        count = 4 if group in ('press', 'win', 'collect') else 3 if group in ('turn', 'oops', 'swish') else 2
        for i in range(count):
            key = group + str(i)
            write(fleet / (key+'.ogg'), push(key, group, length), .098)
    for key in LOOPS:
        path = fleet / (key+'.ogg') if key.endswith('Loop') else (
            post/'garden.ogg' if key == 'garden' else ROOT/'islands'/key/'music.ogg')
        write(path, landscape(key), .064)
    print('生成 4 种点击、4 种自然声景、43 种车辆反馈与 4 种行进声。')


if __name__ == '__main__':
    main()
