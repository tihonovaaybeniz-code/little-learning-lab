"""从随项目提供的开放字体取字形轮廓，绘制四个应用的矢量标题和桌面图标。"""
from pathlib import Path
import subprocess

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
FONT = ROOT / 'islands/common/fonts/LXGW975YuanSC-700W.ttf'
TITLES = {'paint': '小芽彩虹画室', 'math': '小芽数学乐园', 'english': '小芽英语小镇', 'post': '小芽识字邮局'}
THEME = {
    'paint': ('#ff826a', '#dc374e'), 'math': ('#57d9e1', '#2375bc'),
    'english': ('#c18af7', '#714bc4'), 'post': ('#60d8ae', '#118a7d')
}
LEAVES = """
<path d="M-3-1Q-64-89-95-38Q-94-5-3-1Z" fill="#8cc532" stroke="#4a9c48" stroke-width="8"/>
<path d="M-4 1Q15-85 70-65Q83-26-4 1Z" fill="#b3df48" stroke="#63ac40" stroke-width="8"/>
<path d="M-16-12Q-48-34-71-33M9-16Q24-44 51-46"
      fill="none" stroke="#f5f6a0" stroke-width="6" stroke-linecap="round"/>"""


def gradient(label, start, end):
    return (f'<linearGradient id="{label}" x1="0%" x2="0%" y1="0%" y2="100%">'
            f'<stop offset="0" stop-color="{start}"/><stop offset="1" stop-color="{end}"/></linearGradient>')


def letters(key, text, font):
    glyphs = font.getGlyphSet()
    chars = font.getBestCmap()
    paths = []
    for i, char in enumerate(text):
        pen = SVGPathPen(glyphs)
        glyphs[chars[ord(char)]].draw(pen)
        paths.append(pen.getCommands())
    tones = [('#45d5b0', '#108574'), ('#ffca4f', '#ee7824'), THEME[key]]
    defs = ''.join(gradient('g'+str(i), *pair) for i, pair in enumerate(tones))
    svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="480" viewBox="0 0 1440 480">',
           f'<defs>{defs}</defs>', '<g stroke-linecap="round" stroke-linejoin="round">']
    # 先画整行的暖色厚边，再画字面，避免相邻汉字把彼此遮住。
    size = 222/font['head'].unitsPerEm
    for border, width, offset in [('#c97536', 245, 20), ('#ffd177', 224, 4),
                                  ('#fff6d9', 187, 0), ('#fffdf1', 84, -3), ('', 8, -5)]:
        for i, path in enumerate(paths):
            x, y = 51+222*i, 342+[6, -7, -2, -11, 0, 6][i]+offset
            fill = border or f'url(#g{i//2})'
            transform = f'translate({x},{y}) rotate({[-4, 2, -2, 3, -1, 4][i]}) scale({size},-{size})'
            svg.append(f'<path transform="{transform}" fill="{fill}" stroke="{fill}" stroke-width="{width}" d="{path}"/>')
    svg.extend(['</g>', f'<g transform="translate(322,110)">{LEAVES}</g>',
                '<path d="M1165 49Q1171 93 1210 95Q1170 99 1165 142Q1160 99 1120 95Q1158 93 1165 49Z" '
                'fill="#ffd862" stroke="#fff6ca" stroke-width="6"/>', '</svg>'])
    return '\n'.join(svg)


SYMBOLS = {
    'paint': """<path fill="#ffcc52" stroke="#b85330" stroke-width="6"
                  d="M-63-40C-30-88 81-55 72 6C67 38 20 14 18 43C10 76-96 43-63-40Z"/>
                 <circle cx="-36" cy="-22" r="14" fill="#e9445c"/>
                 <circle cx="-3" cy="-32" r="13" fill="#47b487"/>
                 <circle cx="30" cy="-21" r="13" fill="#427fd8"/>
                 <circle cx="-25" cy="16" r="13" fill="#fff9dd"/>""",
    'math': """<rect x="-18" y="-66" width="36" height="132" rx="17" fill="#18817e"/>
                <rect x="-66" y="-18" width="132" height="36" rx="17" fill="#18817e"/>
                <circle cx="49" cy="-50" r="15" fill="#ffab31"/>
                <circle cx="-49" cy="50" r="15" fill="#ff7654"/>""",
    'english': """<path d="M-52 46L0-57L52 46M-31 14H31" fill="none" stroke="#7452c6"
                    stroke-linejoin="round" stroke-linecap="round" stroke-width="29"/>""",
    'post': """<rect x="-67" y="-48" width="134" height="96" rx="16" fill="#ffb83a" stroke="#b35f33" stroke-width="6"/>
               <path d="M-61-39L0 6L61-39" fill="none" stroke="#b35f33" stroke-width="7"/>
               <circle cy="8" r="20" fill="#ea4c46"/><circle cx="-4" cy="1" r="6" fill="#ffb385"/>"""
}


def icon(key):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 432 432">
<defs>{gradient("back", *THEME[key])}</defs>
<rect width="432" height="432" rx="97" fill="url(#back)"/>
<g transform="translate(216,224)">
  <circle cy="10" r="113" fill="#842f31" opacity=".33"/>
  <circle r="113" fill="#fff4c5" stroke="#fffef3" stroke-width="10"/>
  <g transform="translate(0,-78) scale(.7)">{LEAVES}</g>
  <g transform="translate(0,8)">{SYMBOLS[key]}</g>
</g>
</svg>"""


if __name__ == '__main__':
    with TTFont(FONT) as source:
        for key, title in TITLES.items():
            folder = ROOT / 'post/art' if key == 'post' else ROOT / 'islands' / key
            name = 'title.svg' if key == 'post' else 'logo.svg'
            (folder/name).write_text(letters(key, title, source)+'\n', encoding='utf-8')
            subprocess.run(['rsvg-convert', '-o', str(folder/'icon.png')], input=icon(key).encode(), check=True)
