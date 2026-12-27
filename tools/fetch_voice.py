"""取得识字邮局离线跟读模块的依赖。可从镜像手动下载原始归档，校验规则相同。"""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import tarfile
import tempfile
from urllib.request import urlopen
import zipfile

TOOLS = Path(__file__).resolve().parent
CACHE = TOOLS.parent / '.build' / 'voice'
BASE = 'https://github.com/k2-fsa/sherpa-onnx/releases/download/'
AAR = 'v2.0.4/sherpa-onnx-static-link-onnxruntime-2.0.4.aar'
MODEL = 'kws-models/sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01-mobile.tar.bz2'
DIGEST = {
    AAR: '0a8a733aeec4da28f0a22375606ee1c7d8b9c7125babd707a9a0d4e3a3975087',
    MODEL: 'b812a043aef628a6915f89cb9a94e55f8e87e89ff904b516f822d7e0a3e6de2b',
}
ABIS = ('arm64-v8a', 'armeabi-v7a')
JNI = 'libsherpa-onnx-jni.so'
NETWORK = {
    'encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx': 'encoder.onnx',
    'decoder-epoch-12-avg-2-chunk-16-left-64.onnx': 'decoder.onnx',
    'joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx': 'joiner.onnx',
    'tokens.txt': 'tokens.txt', 'README.md': 'README.md', 'notes.md': 'notes.md'
}


def check(path, expected):
    with path.open('rb') as stream:
        digest = hashlib.file_digest(stream, 'sha256').hexdigest()
    if digest != expected:
        raise ValueError(f'校验不符，已停止使用 {path.name}，实际 SHA-256 为 {digest}')


def verify(folder):
    for row in (TOOLS / 'android/sha256.txt').read_text(encoding='utf-8').splitlines():
        expected, item = row.split(maxsplit=1)
        check(folder / item, expected)


def obtain(key, archives, scratch):
    filename = Path(key).name
    if archives:
        path = archives / filename
    else:
        path = scratch / filename
        print('下载', filename, flush=True)
        with urlopen(BASE + key, timeout=90) as response, path.open('wb') as out:
            shutil.copyfileobj(response, out)
    check(path, DIGEST[key])
    return path


def extract(folder, archives=None):
    folder.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=folder.parent) as temp:
        stage = Path(temp)
        result = stage / 'verified'
        result.mkdir()
        with zipfile.ZipFile(obtain(AAR, archives, stage)) as aar:
            (result / 'kws-api.jar').write_bytes(aar.read('classes.jar'))
            for abi in ABIS:
                (result / abi).mkdir()
                (result / abi / JNI).write_bytes(aar.read(f'jni/{abi}/{JNI}'))
        # 仅读出白名单中的普通文件，不采用归档中的目录或链接。
        (result / 'zh').mkdir()
        with tarfile.open(obtain(MODEL, archives, stage), mode='r:bz2') as model:
            for item in model:
                name = Path(item.name).name
                if item.isfile() and name in NETWORK:
                    with model.extractfile(item) as src, (result / 'zh' / NETWORK[name]).open('xb') as dst:
                        shutil.copyfileobj(src, dst)
        verify(result)
        if folder.exists():
            verify(folder)
        else:
            os.replace(result, folder)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--archives', type=Path, help='已有两个原始压缩包的本地目录')
    opts = parser.parse_args()
    if not CACHE.exists():
        extract(CACHE, opts.archives)
    verify(CACHE)
    print('离线跟读的 9 个依赖文件均通过校验')
