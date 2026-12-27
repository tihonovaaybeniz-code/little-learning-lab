"""发布前将项目和第三方说明装入 APK 副本。之后应先对齐，再签名。"""
import argparse
from pathlib import Path
import shutil
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
APPS = ('paint', 'math', 'english', 'post', 'cloud', 'theatre', 'fleet')


def notices(app):
    if app not in APPS:
        raise ValueError('不支持的游戏')
    yield 'LICENSE.txt', ROOT / 'LICENSE'
    yield 'THIRD_PARTY_NOTICES.md', ROOT / 'THIRD_PARTY_NOTICES.md'
    yield 'SOURCE.txt', None
    if app == 'theatre':
        yield 'OFL-975.txt', ROOT / 'theatre/Assets/Resources/OFL-975.txt'
        yield 'Apache-2.0.txt', ROOT / 'licenses/Apache-2.0.txt'
    if app == 'post':
        yield 'zipformer-model.md', ROOT / 'licenses/zipformer-model.md'


def attach(app, source, destination):
    # 使用独立输出，避免误改开发者已有的已签名安装包。
    destination.parent.mkdir(exist_ok=True, parents=True)
    with source.open('rb') as src, destination.open('xb') as dst:
        shutil.copyfileobj(src, dst)
    with ZipFile(destination, 'a') as pkg:
        if 'AndroidManifest.xml' not in pkg.namelist():
            raise ValueError('缺少安卓清单')
        for name, path in notices(app):
            entry = ZipInfo('assets/open-source/' + name)
            if entry.filename in pkg.namelist():
                raise ValueError('已包含发布说明，请使用构建步骤的原始输出')
            data = path.read_bytes() if path else b'https://github.com/tihonovaaybeniz-code/little-learning-lab\n'
            pkg.writestr(entry, data, compress_type=ZIP_DEFLATED)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app', choices=APPS)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    attach(args.app, args.source, args.output)
