"""将通用语音切成各游戏实际读取的资源，同时核对格式、时长、角色与口型。"""
import argparse
import io
import json
from collections import defaultdict
from pathlib import Path
import subprocess

import numpy as np
import soundfile as sf

from prepare import filename, load, plan, HERE, ROOT, SUBJECTS


def save_json(path, table):
    path.write_text(json.dumps(table, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')


def envelope(samples):
    # 每 40 毫秒记录一格，使用分位数归一化，爆破音不会压低整句话的口型。
    blocks = np.pad(samples, (0, -len(samples) % 960)).reshape(-1, 960)
    power = np.sqrt(np.mean(blocks * blocks, axis=1))
    levels = np.clip((power / max(.01, np.percentile(power, 91)) - .034) / .966, 0, 1)
    return ''.join('0123456789abcdef'[level] for level in np.rint(levels ** .69 * 15).astype(int))


def check(raw, key):
    with sf.SoundFile(io.BytesIO(raw)) as f:
        if (f.format, f.subtype, f.channels, f.samplerate) != ('OGG', 'VORBIS', 1, 24000):
            raise ValueError(f'编码格式不符 {key}')
        samples = f.read(dtype='float32')
        if not np.isfinite(samples).all() or not 0.165 < len(samples)/f.samplerate < 24:
            raise ValueError(f'有效时长异常 {key}')
        if not .045 < np.max(np.abs(samples)) < .995:
            raise ValueError(f'峰值异常 {key}')
        return samples


def group_path(group):
    if group in SUBJECTS:
        return ROOT / 'islands' / group / 'voice'
    return ROOT / {'theatre': 'theatre/Assets/Resources/Voices', 'voyage': 'post/voice', 'fleet': 'fleet/app/src/main/assets/voice',
                   'cloud': 'cloud/assets/voice', 'bridge': 'bridge/voice', 'post': 'post/audio'}[group]


def write_group(group, entries, cache):
    folder = group_path(group)
    folder.mkdir(exist_ok=True, parents=True)
    settings = load(HERE / 'text' / (group + '.json')) if group in (*SUBJECTS, 'voyage') else {}
    index, face = {}, {}
    packs = defaultdict(bytearray)
    duration = 0.
    for key, item in entries:
        raw = (cache / filename(item)).read_bytes()
        samples = check(raw, key)
        duration += len(samples)/24000
        if group == 'bridge':
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', 'pipe:0', '-map_metadata', '-1',
                            '-codec:a', 'libmp3lame', '-q:a', '3', str(folder / f'{key}.mp3')],
                           input=raw, check=True)
        elif group in ('fleet', 'post', 'theatre', 'cloud'):
            (folder / f'{key}.ogg').write_bytes(raw)
        elif group == 'voyage':
            role, line, area = settings[key]
            data = packs[area]
            index[key] = [role, line, area, len(data), len(raw)]
            data.extend(raw)
        else:
            data = packs['lines']
            index[key] = [len(data), len(raw)]
            data.extend(raw)
            role = key.split('|', 1)[0] if '|' in key else settings[key]
            if item[0] == 'en' and role == 'guide':
                role = 'teacher'
            face[key] = [role, envelope(samples)]
    for name, data in packs.items():
        if Path(name).name != name:
            raise ValueError('分卷名称无效')
        (folder / f'{name}.bin').write_bytes(data)
    if group == 'voyage':
        save_json(ROOT / 'post/src/voice_map.json', index)
    elif group in SUBJECTS:
        save_json(folder / 'expression.json', face)
        save_json(folder / 'index.json', index)
    print(f'{group} 共 {len(entries)} 条，时长 {duration:.1f} 秒，分卷 {len(packs)} 个', flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('cache', type=Path)
    parser.add_argument('--only', nargs='+', choices=(*SUBJECTS, 'post', 'voyage', 'fleet', 'bridge', 'theatre', 'cloud'))
    args = parser.parse_args()
    groups = defaultdict(list)
    for area, key, details in plan():
        if not args.only or area in args.only:
            groups[area].append((key, details))
    missing = [key for rows in groups.values() for key, item in rows if not (args.cache / filename(item)).is_file()]
    if missing:
        raise SystemExit(f'缺少 {len(missing)} 条语音，前五条为 {missing[:5]}')
    for area, rows in groups.items():
        write_group(area, rows, args.cache)
