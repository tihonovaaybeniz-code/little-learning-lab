"""用标准库检查课程和资源引用。只读仓库，不启动游戏或访问网络。"""
from collections import defaultdict
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools/speech'))
from prepare import load, plan, SUBJECTS

POST = ROOT / 'post'


def require(condition, message):
    if not condition:
        raise ValueError(message)


def bank(path, items):
    """分卷不能有缺口或交叠，索引必须指向同一段完整的 Ogg 音频。"""
    require(path.is_file(), f'找不到分卷 {path}')
    with path.open('rb') as source:
        for start, size, title in sorted(items):
            require(start == source.tell() and size > 0, f'{path.name} 的 {title} 偏移或长度无效')
            data = source.read(size)
            require(len(data) == size, f'{title} 录音长度不足')
            page = 0
            pos = 0
            while pos < size:
                header = data[pos:pos+27]
                require(len(header) == 27 and header[:5] == b'OggS\x00', f'{title} 页头无效')
                require(int.from_bytes(header[18:22], 'little') == page, f'{title} 页序不连续')
                segments = header[26]
                pos += 27
                pos += segments + sum(data[pos:pos+segments])
                page += 1
                require(bool(header[5] & 4) == (pos == size), f'{title} 结束位置不符')
            require(pos == size and page >= 3 and b'\x01vorbis' in data[:128], f'{title} 编码无效')
        require(not source.read(1), f'{path.name} 存在无索引录音')


def audio():
    entries = defaultdict(list)
    for group, key, _ in plan():
        entries[group].append(key)
    for group, keys in entries.items():
        require(len(keys) == len(set(keys)), f'{group} 有重复台词索引')
        if group in SUBJECTS:
            folder = ROOT / 'islands' / group / 'voice'
            offsets = load(folder / 'index.json')
            face = load(folder / 'expression.json')
            require(set(keys) == offsets.keys() == face.keys(), f'{group} 声音和口型表不一致')
            for key, (role, envelope) in face.items():
                require(role and envelope and set(envelope) <= set('0123456789abcdef'), f'{key} 口型无效')
            bank(folder / 'lines.bin', [(*offsets[k], k) for k in keys])
        elif group == 'voyage':
            index = load(POST / 'src/voice_map.json')
            source = load(ROOT / 'tools/speech/text/voyage.json')
            require(set(keys) == index.keys(), '邮局语音表不完整')
            parts = defaultdict(list)
            for key, values in index.items():
                require(values[:3] == source[key] and Path(values[2]).name == values[2], f'{key} 角色或分卷不符')
                parts[values[2]].append((*values[3:], key))
            for part, items in parts.items():
                bank(POST / 'voice' / (part + '.bin'), items)
        else:
            dest = {'bridge': 'bridge/voice', 'post': 'post/audio', 'cloud': 'cloud/assets/voice',
                    'fleet': 'fleet/app/src/main/assets/voice', 'theatre': 'theatre/Assets/Resources/Voices'}
            for key in keys:
                name = ROOT / dest[group] / (key + ('.mp3' if group == 'bridge' else '.ogg'))
                if group == 'bridge':
                    with name.open('rb') as stream:
                        require(stream.read(3).startswith((b'ID3', b'\xff')), f'{key} 缺少网页录音')
                else:
                    bank(name, [(0, name.stat().st_size, key)])
    print('录音和口型索引通过，共', sum(map(len, entries.values())), '条')


def literacy():
    book = load(POST / 'src/journey.json')
    cards, groups = book['cards'], book['groups']
    names = {card['c'] for card in cards}
    glyphs = load(POST / 'src/medians.json')['glyphs']
    sheets = load(POST / 'src/illustrations.json')
    readings = load(ROOT / 'tools/speech/text/readings.json')
    require((len(book['areas']), len(groups), len(cards)) == (30, 300, 1200), '识字路线不完整')
    require(len(sheets) == len(names) == len(cards) and names == glyphs.keys() == readings.keys(), '字卡音形表不符')
    for n, (card, (part, x, y, width, height)) in enumerate(zip(cards, sheets)):
        require(card['n'] == n and card['c'] == groups[n // 4]['letters'][n % 4], f'字卡序号不符 {n}')
        require(card['py'] and readings[card['c']] and glyphs[card['c']], f'缺少拼音或笔画 {n}')
        require(min(x, y) >= 0 and min(width, height) > 0, f'插图索引无效 {n}')
        if card.get('icon'):
            require((POST / 'art/icons' / (card['icon'] + '.png')).is_file(), f'缺少字卡图标 {n}')
    for i, group in enumerate(groups):
        area = i // 10 + 1
        story = load(POST / f'groups/a{area:02}/g{i:03}.json')
        require((story['area'], story['group'], story['letters']) == (area, i, group['letters']), f'故事和字卡不符 {i}')
    pieces = {r[0] for r in sheets}
    require(pieces == {p.stem for p in (POST / 'sheets').glob('*.bin')}, '插图分卷索引错误')
    for part in pieces:
        image = POST / 'sheets' / (part + '.bin')
        with image.open('rb') as stream:
            tag, size, form = struct.unpack('<4sI4s', stream.read(12))
            require(tag == b'RIFF' and form == b'WEBP' and size + 8 == image.stat().st_size, f'插图分卷损坏 {part}')
    print('字卡', len(names), '组数', len(groups), '笔画', sum(map(len, glyphs.values())), '插图分卷', len(pieces))


def stories():
    chapters = [chapter for file in sorted((ROOT / 'theatre/Assets/Resources/Story').glob('season*.json'))
                for chapter in load(file)['chapters']]
    require(len(chapters) == len({c['id'] for c in chapters}) == 52, '剧场章节不完整或重复')
    episodes = load(ROOT / 'cloud/levels/journey.json')['episodes']
    require([e['id'] for e in episodes] == list(range(1, 27)), '花信关卡顺序异常')
    models = sorted((ROOT / 'cloud/assets').rglob('*.glb'))
    require(len(models) == 10, '花信模型数量不符')
    for model in models:
        with model.open('rb') as stream:
            magic, version, size = struct.unpack('<4sII', stream.read(12))
            require((magic, version, size) == (b'glTF', 2, model.stat().st_size), f'模型文件损坏 {model.name}')
    roster = (ROOT / 'fleet/app/src/main/assets/fleet.txt').read_text(encoding='utf-8').splitlines()
    require(len(roster) == 96 and all(v.split('|')[0] for v in roster), '车队名册不符')
    print('剧场故事', len(chapters), '花信关卡', len(episodes), '花信模型', len(models), '车辆', len(roster))


if __name__ == '__main__':
    literacy()
    stories()
    audio()
