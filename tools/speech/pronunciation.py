"""课程用的读音表。单字使用卡片拼音，词句优先匹配较长的词。"""
import re
import unicodedata
from prepare import load, ROOT

_INITIALS = dict(zip('zh ch sh b p m f d t n l g k h j q x r z c s'.split(),
                     'ㄓㄔㄕㄅㄆㄇㄈㄉㄊㄋㄌㄍㄎㄏㄐㄑㄒㄖㄗㄘㄙ'))
_FINALS = dict(zip('a o e i u v ai ei ao ou an en ang eng er ia ie iao iu ian in iang ing iong ua uo uai ui uan un uang ong ve van vn'.split(),
                   'ㄚㄛㄜㄧㄨㄩㄞㄟㄠㄡㄢㄣㄤㄥㄦ压ㄝ要又言阴阳应用穵我外为万文王中月元云'))
_ZERO = dict(zip('yi ya ye yao you yan yin yang ying yong wu wa wo wai wei wan wen wang weng yu yue yuan yun'.split(),
                 'ㄧ压ㄝ要又言阴阳应用ㄨ穵我外为万文王翁ㄩ月元云'))


def syllable(pinyin):
    """将字卡的带调拼音映射到 Kokoro 中文音素，同音不同调也要区分。"""
    value = unicodedata.normalize('NFD', pinyin)
    tone = next((str(i+1) for i, mark in enumerate('\u0304\u0301\u030c\u0300') if mark in value), '5')
    plain = ''.join(c for c in value.replace('u\u0308', 'v') if not unicodedata.combining(c))
    if plain in _ZERO:
        return [_ZERO[plain], tone]
    initial = next((s for s in _INITIALS if plain.startswith(s)), '')
    final = plain[len(initial):]
    if initial in ('j', 'q', 'x') and final.startswith('u'):
        final = 'v' + final[1:]
    token = _FINALS[final]
    if final == 'i':
        if initial in ('z', 'c', 's'):
            token = 'ㄭ'
        if initial in ('zh', 'ch', 'sh', 'r'):
            token = '十'
    return ([_INITIALS[initial]] if initial else []) + [token, tone]


def table(path):
    return {head: tail.split() for line in path.read_text(encoding='utf-8').splitlines()
            if line.strip() for head, tail in [line.split(' ', 1)]}


class Reader:
    def __init__(self, folder):
        self.solo = {card['c']: syllable(card['py']) for card in load(ROOT/'post/src/journey.json')['cards']}
        self.zh = table(folder/'lexicon-zh.txt')
        self.en = table(folder/'lexicon-us-en.txt')
        # 量词、动作词和名称容易发生歧义，按玩法中的用法选读音。
        for word, pronunciation in {
            '切开':'qiē kāi', '切成':'qiē chéng', '爪印':'zhuǎ yìn', '爪子':'zhuǎ zi',
            '番茄':'fān qié', '晒干':'shài gān', '一撇':'yì piě', '背起':'bēi qǐ',
            '小芽':'xiǎo yá', '小车':'xiǎo chē', '团子':'tuán zi', '长长':'cháng cháng',
            '车斗':'chē dǒu', '挖斗':'wā dǒu', '冷藏':'lěng cáng', '缆车':'lǎn chē',
            '数一数':'shǔ yi shǔ', '数数':'shǔ shù', '数到':'shǔ dào', '数一遍':'shǔ yí biàn',
            '音乐':'yīn yuè', '收好':'shōu hǎo', '载重':'zài zhòng', '好看':'hǎo kàn',
            '为你':'wèi nǐ', '跟读':'gēn dú', '听一听':'tīng yi tīng', '点一点':'diǎn yi diǎn',
            '识字':'shí zì', '重来':'chóng lái', '重新':'chóng xīn', '空白':'kòng bái',
            '小老师':'xiǎo lǎo shī', '挑一挑':'tiāo yi tiāo', '走一走':'zǒu yi zǒu',
            '一行':'yì háng', '两行':'liǎng háng', '每行':'měi háng', '哪行':'nǎ háng',
            '重试':'chóng shì', '重样':'chóng yàng', '重复':'chóng fù', '转动':'zhuàn dòng',
            '转圈':'zhuàn quān', '转转':'zhuàn zhuàn', '转一转':'zhuàn yi zhuàn',
            '发带':'fà dài', '发色':'fà sè', '发夹':'fà jiā', '发饰':'fà shì', '头发':'tóu fa',
            '量一量':'liáng yi liáng', '调出':'tiáo chū', '调得':'tiáo de', '空着':'kòng zhe',
            '空座':'kòng zuò', '空位':'kòng wèi', '空椅':'kòng yǐ', '空了':'kòng le',
            '还给大家':'hái gěi dà jiā', '得用':'děi yòng', '够得着':'gòu de zháo',
            '我得让':'wǒ děi ràng', '还得':'hái děi', '也得了':'yě dé le', '针得一起':'zhēn děi yì qǐ',
            '背着光':'bèi zhe guāng', '背着':'bēi zhe', '背好':'bēi hǎo', '背稳':'bēi wěn',
            '背在':'bēi zài', '背回':'bēi huí', '背果':'bēi guǒ', '要背':'yào bēi',
            '各地':'gè dì', '营地':'yíng dì', '泥地':'ní dì', '蹬地':'dēng dì',
            '地里':'dì lǐ', '分得':'fēn de', '一样':'yí yàng', '吹得到':'chuī de dào',
            '量尺':'liáng chǐ', '一只':'yì zhī', '好奇':'hào qí', '干了':'gān le',
            '小铺':'xiǎo pù', '店铺':'diàn pù', '当作':'dàng zuò', '数完':'shǔ wán',
            '一个一个数':'yí gè yí gè shǔ', '种花':'zhòng huā', '种上':'zhòng shàng'
        }.items():
            self.zh[word] = [p for part in pronunciation.split() for p in syllable(part)]
        # 补上绘本里的拟声词、缩写和复数，遇到后续新词直接报错，避免跳词。
        self.en.update({
            'ay': ['ˈ','A'], 'choo': ['ʧ','ˈ','u'], 'shh': ['ʃ','ʃ'],
            'raindrops': 'ɹ ˈ A n d ɹ ˌ ɑ p s'.split(), 'wanted': 'w ˈ ɑ n t ɪ d'.split()
        })
        for word in ('tickets', 'makes', 'robots', "what's", "that's", "robot's", 'wants', 'snowflakes'):
            self.en[word] = self.en[word[:-1].rstrip("'")] + ['s']
        for word in ("here's", "how's", "teddy's", "bird's", 'begins', 'curtains', 'strawberries',
                     "pig's", 'opens', "bear's", 'mountains', "where's"):
            root = 'strawberry' if word == 'strawberries' else word[:-1].rstrip("'")
            self.en[word] = self.en[root] + ['z']

    def contextual(self, chunk, key, pos):
        # 有些量词和动词没有固定的词边界，不能用词库中的第一个读音代替。
        if len(key) == 1:
            before = chunk[:pos]
            after = chunk[pos+1:]
            if key == '只' and before.endswith(tuple('零一二两三四五六七八九十几每哪这那有做像换画')):
                return syllable('zhī')
            if key == '长' and not (before.endswith('往下') or after.startswith(('高','满','出','多高','着','什','新','大','成','在'))):
                return syllable('cháng')
            if key == '数' and not before.endswith(('个','块','泡','层','小时','颗','的')):
                return syllable('shǔ')
            if key == '种' and after.startswith(('进','在','到','几','着','一','上')):
                return syllable('zhòng')
            if key == '转' and (after.startswith(('一圈','起来','起','半圈','满','着','呀')) or before.endswith(('车轮','风车','陀螺','慢慢'))):
                return syllable('zhuàn')
            if key == '量' and not before.endswith(('力','数','重','能','容')):
                return syllable('liáng')
            if key == '铺' and not before.endswith(('书','店','商','小','画','布')):
                return syllable('pū')
            if key == '划' and after.startswith(('开','着')):
                return syllable('huá')
            if key in ('系','弹','干'):
                return syllable({'系':'jì','弹':'tán','干':'gān'}[key])
        return self.zh[key]

    def phones(self, language, line):
        if language == 'single':
            assert len(line.rstrip('。！')) == 1, line
            return self.solo[line[0]] + ['.']
        words = []
        chunks = re.findall(r"[a-zA-Z']+|[一-鿿]+|[，、。！？.,!?]", line)
        for index, chunk in enumerate(chunks):
            if chunk[0].isascii() and chunk[0].isalpha():
                if words and words[-1] != ' ':
                    words.append(' ')
                word = chunk.lower()
                following = chunks[index+1] if index+1 < len(chunks) else ''
                if word == 'the' and following and following[0] not in 'aeiou':
                    words += ['ð', 'ə']
                elif word == 'a' and following and following.isalpha():
                    words.append('ə')
                else:
                    words += self.en[word]
            elif '一' <= chunk[0] <= '鿿':
                pos = 0
                while pos < len(chunk):
                    key = next(chunk[pos:pos+i] for i in range(min(10, len(chunk)-pos), 0, -1)
                               if chunk[pos:pos+i] in self.zh)
                    words += self.contextual(chunk, key, pos)
                    pos += len(key)
            else:
                words.append(chunk.translate(str.maketrans('，、。！？', ',,.!?')))
        return words
