"""把各组文案变成通用合成语音任务。只使用本地模型，不采集用户音频。"""
from pathlib import Path
import hashlib
import json
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SUBJECTS = ('paint', 'math', 'english')


def load(path):
    return json.loads(path.read_text(encoding='utf-8'))


def cue(line, role, solo=False):
    """语音索引可以包含扮演者前缀，实际朗读须去掉它。"""
    if '|' in line:
        role, line = line.split('|', 1)
    line = line.strip().replace('“', '').replace('”', '')
    if re.search('[一-鿿]', line):
        # 单字单独使用教材拼音，避免修改“还书”后连带改变“还有”等词。
        model = 'single' if solo else 'zh_en'
        line = line.replace('字母A', '字母 ay').replace('字母S', '字母 s').replace('字母J', '字母 j')
        speed = .84 if solo else (.98 if role == 'heart' else .96)
    else:
        model = 'en'
        # 课上单独的字母 A 是字母名，句中冠词沿用英文模型。
        if line == 'A':
            line = 'ay'
        line = line.lower().replace('-', ' ')
        for before, after in [('sandcastle', 'sand castle'), ('peekaboo', 'peek a boo'),
                              ("wheel's", 'wheels'), ('whee', 'wee'), ('brr', 'burr')]:
            line = re.sub(r"\b" + before + r"\b", after, line)
        speed = .90 if ' ' not in line else (.93 if role == 'bunny' else .92)
    if line[-1] not in '，。！？.!?':
        line += '.' if model == 'en' else '。'
    if model == 'en':
        # 词卡统一选用收音干净的英文音色。长句对话再区分第二位发言人。
        speaker = 14 if role == 'bear' and len(line.split()) >= 3 else 3
    else:
        speaker = 14 if role == 'heart' and len(line) > 2 else 3
    return model, line, speed, speaker


def plan():
    for subject in SUBJECTS:
        for text, role in load(HERE/'text'/f'{subject}.json').items():
            yield subject, text, cue(text, role)
    for key, (role, text) in load(ROOT/'post/src/lines.json').items():
        yield 'post', key, cue(text, role, key.startswith('say'))
    for key, (role, text, _) in load(HERE/'text/voyage.json').items():
        yield 'voyage', key, cue(text, role, key.startswith('vc'))
    for key, text in load(HERE/'text/fleet.json').items():
        yield 'fleet', key, cue(text, 'guide')
    for key, text in load(HERE/'text/theatre.json').items():
        yield 'theatre', key, cue(text, 'guide')
    for key, text in load(HERE/'text/cloud.json').items():
        if hashlib.sha256(text.encode()).hexdigest()[:16] != key:
            raise ValueError('花信旁白编号与台词不符')
        yield 'cloud', key, cue(text, 'guide')
    for n, text in enumerate((ROOT/'bridge/台词.txt').read_text(encoding='utf-8').splitlines()):
        yield 'bridge', str(n), cue(text, 'guide')


def filename(item):
    return hashlib.sha256(repr(item).encode('utf-8')).hexdigest() + '.ogg'
