"""从四季故事表编译两卷互动剧本。每个选择都有一条独立分路、一次接力和一次动手操作。"""
from pathlib import Path
import json

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent/'theatre/Assets/Resources/Story'
NAMES = dict(item.split(':') for item in """
clock:时钟 bread:面包 vault:小箱子 flask:小瓶子 pie:果派 clover:三叶草 candy:糖果 cake:蛋糕
note:音符 shoe:鞋子 mirror:镜子 berry:浆果 camera:相机 paw:爪印 candle:蜡烛 stamp:印章 letter:信封
bubble:泡泡 case:小盒子 flower:花朵 gem:宝石 broccoli:西兰花 cup:水杯 heart:爱心 star:星星 ball:皮球
book:图书 moon:月亮 drop:水滴 sun:太阳 leaf:叶子 key:钥匙 ribbon:彩带 cloud:云朵 bell:铃铛 pencil:铅笔
ear:耳朵 flag:小旗 butterfly:蝴蝶 satchel:背包 badge:徽章 paper:纸片 floss:棉花糖 tray:托盘
pot:花盆 handle:把手 wing:翅膀 carpet:垫子 calendar:日历 robot:机器人 ice:冰块
""".split())
BOARDS = {
    'twins': '找出三对一样的图案。', 'bloom': '点一点，让每一朵小花开起来。',
    'seek': '看看上面的样品，找到一样的。', 'deliver': '先选下面的，再送到上面一样的家。',
    'mosaic': '交换两个位置，排成样品的顺序。', 'score': '从左到右，照着小图点一遍。',
    'scales': '点多的那一边，分到两边一样多。', 'bridge': '跟着光点，点亮六块踏脚石。'
}
LINKS = {'peek': '找找谁在发光，依次点一点。', 'ferry': '帮小船停靠发亮的码头。',
         'relay': '把小礼物传给亮起来的朋友。'}
SKILLS = {
    'warm': '慢慢按住，帮它暖一暖。', 'pair': '把一样的两件物品连起来。',
    'track': '沿着小路，一个接一个找下去。', 'catch': '把上面的小物放进下面的托盘。',
    'pick': '三件东西里，找找{one}。', 'choose': '选一件你想带走的礼物。',
    'align': '转一转，让两件小物都朝上。', 'pass': '跟着亮光，把礼物传一圈。',
    'weave': '从亮点开始，绕一圈再回到原点。', 'compare': '上面和下面哪里不同？点点下面那一个。',
    'gather': '把上面的东西都收到包里。', 'lower': '从上往下，依次收好前两件。',
    'peel': '点开外面两层，看看藏着什么。', 'shrink': '按住一会儿，让它变小。',
    'inflate': '慢慢按住，把泡泡吹大。', 'release': '亮灯再点，两盏灯依次放行。',
    'tap': '轻点一下，把它唤醒。', 'wait': '点亮第一盏灯，等下一盏也亮起来。',
    'brake': '让两件摇动的小物都停下来。', 'path': '跟着光点连成一条路，绕过中间的冰块。',
    'still': '找出没有晃动的那一件。', 'split': '从背包里给两边各送一份礼物。',
    'recall': '还记得开头选的是哪件东西吗？'
}
SOUNDS = {}


def line(text):
    if text not in SOUNDS:
        SOUNDS[text] = 'line%03d' % len(SOUNDS)
    return SOUNDS[text]


def task(key, mode, text, tip, items, **params):
    return dict(id=key, play=mode, line=text, guide=line(text), caption=tip, hint=line(tip),
                items=items, options=[NAMES[k] for k in items], **params)


def board(i, route, text, trio):
    mode = list(BOARDS)[(i + (route-1)*3) % len(BOARDS)]
    order = {
        'twins': ['012201', '112020'], 'bloom': ['', ''], 'deliver': ['201', '120'],
        'mosaic': ['120', '201'], 'score': ['0120', '10212'], 'seek': ['210021', '011202'],
        'scales': ['1531', '5135'], 'bridge': ['031425', '013452']
    }[mode][(i//8+route) % 2]
    parts = [] if mode == 'mosaic' else trio[:2] if mode == 'scales' else trio
    value = task('route'+str(route), mode, text, BOARDS[mode], parts,
                 route=route, order=order, targets='102' if mode == 'seek' else '', reprise=text)
    if mode == 'mosaic':
        value['options'] = [NAMES[k] for k in trio]
    return value


def skill(i, trio):
    kind = list(SKILLS)[i % len(SKILLS)]
    one, two, three = trio
    idx = (i//len(SKILLS)+i) % 3
    # 每种规则的数据结构都与运行时校验器一致。相同图案配对时上下两行的顺序不同。
    items, order = {
        'warm': ([one], ''), 'shrink': ([one], ''), 'inflate': (['bubble'], ''),
        'tap': ([three], '0'), 'gather': ([one, two, 'satchel'], ''),
        'catch': ([three, 'tray'], ''), 'split': ([one, two, 'satchel'], ''),
        'lower': (trio, '01'), 'peel': (['paper', 'case', three], '01'),
        'pair': ([one, two, two, one], '10'), 'compare': (trio+trio, str(idx+3)),
        'pick': (trio, str(idx)), 'still': (trio, str(idx)), 'choose': (trio, ''),
        'recall': (trio, ''), 'align': (trio[:2], '12'),
        'release': (trio[:2], '01'), 'wait': (trio[:2], '10'), 'brake': (trio[:2], '01'),
        'track': ([one, three, two, 'badge'], '0213'), 'pass': (trio, '210'),
        'weave': (trio, '0120'), 'path': ([one, two, three, 'flag', 'ice'], '0123')
    }[kind]
    text = SKILLS[kind].format(one=NAMES[trio[idx]])
    if kind == 'compare':
        items[3+idx] = next(x for x in ('robot', 'gem', 'star', 'flag') if x not in trio)
    if kind == 'path':
        items = [k if k != 'ice' else 'gem' for k in items[:4]] + ['ice']
    value = task('work', 'spell', text, text, items, skill=kind, order=order, outcome=three)
    if kind == 'path':
        value['points'] = [465, 553, 590, 292, 998, 292, 1135, 553, 800, 515]
    return value


def compile_chapter(i, row):
    title, visitor, opening, a, first, b, second, items, finish = row.split('|')
    trio = items.split()
    assert len(set(trio)) == len(trio) == 3
    branch = task('choose', 'answer', opening, '选一个你喜欢的办法。', trio[:2])
    branch.update(options=[a, b], steps=[line(a), line(b)])
    mode = list(LINKS)[i % 3]
    link = task('friends', mode, LINKS[mode], LINKS[mode], trio[:1] if mode == 'relay' else trio,
                order=['201', '120', '012', '102'][(i//3) % 4], assist=visitor)
    last = task('home', 'award', finish, '收好礼物，再听一个故事吧。', [trio[-1]])
    acts = [branch, board(i, 1, first, trio), board(i, 2, second, trio), link, skill(i, trio), last]
    return dict(id=f'garden{i+1:02d}', episode=i%26+1, title=title, guest=visitor,
                gift=title+'纪念章', giftMesh=trio[-1], emblem=trio[-1], props=trio, acts=acts)


def documents():
    SOUNDS.clear()
    for phrase in ['选一个故事，一起帮帮忙吧。', '太棒了！', '再试试看。', '一起看这里。']:
        line(phrase)
    rows = [r for r in (HERE/'chapters.txt').read_text(encoding='utf-8').splitlines()
            if r.strip() and not r.startswith('#')]
    assert len(rows) == 52
    catalog = [compile_chapter(i, row) for i, row in enumerate(rows)]
    assert len(set(c['title'] for c in catalog)) == len(catalog)
    for i, title in enumerate(('花园和海岸', '书屋和雪镇')):
        book = dict(season=i+1, title=title, chapters=catalog[i*26:i*26+26])
        if i == 0:
            book['encore'] = dict(title='萤火回声', opening='听一听你做过的选择，找到五件礼物。',
                                  closing='五颗小小的萤火，照亮了回家的路。',
                                  bells=[catalog[n]['id'] for n in [0, 3, 6, 18, 25]])
        yield ROOT/f'season{i+1:02d}.json', book
    yield HERE/'speech/text/theatre.json', {key: text for text, key in SOUNDS.items()}


if __name__ == '__main__':
    for path, doc in documents():
        path.write_text(json.dumps(doc, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print(f'52 个故事，104 条分路，{len(BOARDS)+len(LINKS)+len(SKILLS)} 种互动规则，{len(SOUNDS)} 段语音')
