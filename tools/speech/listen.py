"""将合成范读交给安卓原有的断句、识别和整音节判定。不能据此推断儿童或方言识别率。"""
import argparse
from contextlib import contextmanager
import hashlib
import io
import json
import math
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile

import numpy as np
from scipy.signal import resample_poly
import sherpa_onnx
import soundfile as sf

from prepare import ROOT, plan, filename, load

sys.path.insert(0, str(ROOT / 'tools'))
import fetch_voice

SRC = ROOT / 'tools/android'
GAME = ROOT / 'post'


class Listener:
    def __init__(self, path):
        fetch_voice.verify(path)
        model = path / 'zh'
        weights = {k: str(model / (k + '.onnx')) for k in ('encoder', 'decoder', 'joiner')}
        weights.update(tokens=str(model / 'tokens.txt'), num_threads=1)
        self.general = sherpa_onnx.OnlineRecognizer.from_transducer(
            **weights, decoding_method='greedy_search')
        self.neutral = sherpa_onnx.OnlineRecognizer.from_transducer(
            **weights, decoding_method='modified_beam_search', max_active_paths=8,
            hotwords_file=str(SRC / 'voice/neutral.txt'), hotwords_score=5.25)
        self.names = re.findall(r'"([a-z]+)"', (SRC / 'voice/ReadingTable.java').read_text(encoding='utf-8'))

    def listen(self, engine, raw):
        signal, rate = sf.read(io.BytesIO(raw), dtype='float32')
        factor = math.gcd(rate, 16000)
        pcm = np.pad(resample_poly(signal, 16000 // factor, rate // factor), (8800, 18000))
        # 与安卓一致，20 毫秒一帧，消息中没有题号和目标读音。
        n = min(len(pcm), 320 * 270)
        frames = np.zeros((n + 319) // 320 * 320, dtype='>i2')
        frames[:n] = np.clip(np.rint(pcm[:n]*32767), -32768, 32767)
        writer, reader = engine.stdin, engine.stdout
        writer.write(struct.pack('>i', len(frames)//320) + frames.tobytes())
        writer.flush()
        while (size := struct.unpack('>i', reader.read(4))[0]) > 0:
            decoder = self.neutral if size >= 1000000 else self.general
            samples = np.frombuffer(reader.read(size % 1000000 * 4), dtype='>f4').astype('float32')
            stream = decoder.create_stream()
            stream.accept_waveform(16000, samples)
            stream.input_finished()
            while decoder.is_ready(stream):
                decoder.decode_stream(stream)
            tokens = ' '.join(decoder.tokens(stream)).encode('utf-8')
            writer.write(struct.pack('>i', len(tokens)) + tokens)
            writer.flush()
        return struct.unpack('>i', reader.read(4))[0]


@contextmanager
def probe():
    with tempfile.TemporaryDirectory() as temp:
        scripts = [SRC / 'voice' / f'{p}.java' for p in ('ReadingTable', 'Syllable', 'SpeechWindow')]
        subprocess.run(['javac', '--release', '8', '-encoding', 'UTF-8', '-d', temp,
                        *scripts, SRC / 'checks/Probe.java'], check=True)
        with subprocess.Popen(['java', '-cp', temp, 'org.littlelearninglab.voice.Probe'],
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE) as instance:
            try:
                yield instance
            finally:
                if instance.poll() is None:
                    instance.stdin.write(struct.pack('>i', -1))
                    instance.stdin.flush()
                    instance.wait(timeout=10)
                if instance.returncode:
                    raise RuntimeError('整音节判定进程异常退出')


def samples(cache, partial):
    cards = load(GAME / 'src/journey.json')['cards']
    lookup = {key: item for _, key, item in plan() if item[0] == 'single'}
    packed = None if cache else load(GAME / 'src/voice_map.json')
    for n, card in enumerate(cards):
        key = ('say' if n < 4 else 'vc') + str(n)
        if cache:
            path = cache / filename(lookup[key])
            if partial and not path.exists():
                continue
            raw = path.read_bytes()
        elif n < 4:
            raw = (GAME / 'audio' / (key + '.ogg')).read_bytes()
        else:
            _, _, part, start, length = packed[key]
            with (GAME / 'voice' / (part + '.bin')).open('rb') as inp:
                inp.seek(start)
                raw = inp.read(length)
        yield card, raw


def run(args):
    listener = Listener(args.voice_dir)
    results = []
    answers = {}
    with probe() as engine:
        for card, raw in samples(args.cache, args.partial):
            digest = hashlib.sha256(raw).hexdigest()
            if digest not in answers:
                answers[digest] = listener.listen(engine, raw)
            number = answers[digest]
            recognized = listener.names[number] if number >= 0 else ''
            match = number == card['sound']
            results.append({'字': card['c'], '拼音': card['py'], '识别': recognized, '匹配': match, '摘要': digest})
            if not match:
                print('待核对', card['c'], card['py'], recognized, flush=True)
    correct = sum(item['匹配'] for item in results)
    args.report.parent.mkdir(exist_ok=True, parents=True)
    args.report.write_text(json.dumps(results, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('合成范读音节匹配', correct, '/', len(results))
    if not args.partial and (len(results) != 1200 or correct != 1200):
        raise SystemExit(1)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cache', type=Path, help='合成中间文件目录。默认读取游戏实际封装的音频')
    parser.add_argument('--partial', action='store_true', help='仅清点已合成的样本，不用于验收')
    parser.add_argument('--voice-dir', type=Path, default=fetch_voice.CACHE)
    parser.add_argument('--report', type=Path, default=ROOT / 'build/readings.json')
    run(parser.parse_args())
