"""在本机合成中英文对白。按音素时长剔除模型首尾填充，避免单字前出现杂音。"""
import argparse
from pathlib import Path
import os
import time

import numpy as np
import onnxruntime as ort
import soundfile as sf

from prepare import filename, plan
from pronunciation import Reader
from single import profiles, render_word

RATE = 24000


class Narrator:
    def __init__(self, path):
        self.reader = Reader(path)
        self.profiles = profiles()
        self.tokens = {k: int(v) for row in (path/'tokens.txt').read_text(encoding='utf-8').splitlines()
                       for k, v in [row.rsplit(' ', 1)]}
        self.voices = np.memmap(path/'voices.bin', dtype='<f4', mode='r').reshape(-1, 510, 256)
        config = ort.SessionOptions()
        config.inter_op_num_threads = 1
        config.intra_op_num_threads = 1
        self.model = ort.InferenceSession(str(path/'model.onnx'), sess_options=config,
                                          providers=['CPUExecutionProvider'])

    def generate(self, item, factor=1.0):
        lang, line, speed, speaker = item
        if lang == 'single' or (lang == 'zh_en' and len(line) == 2 and line[0] in '零一二三四五六七八九十'):
            return render_word(self, line[0], self.profiles[line[0]])
        phones = self.reader.phones(lang, line)
        if not 1 <= len(phones) <= 510:
            raise ValueError('语音长度超限')
        inputs = {
            'tokens': np.array([[0] + [self.tokens[k] for k in phones] + [0]], dtype=np.int64),
            'style': self.voices[speaker, len(phones)-1][None, :],
            'speed': np.array([speed * factor], np.float32),
        }
        data, lengths = self.model.run(None, inputs)
        if len(data) != 600 * sum(lengths) or len(lengths) != len(phones)+2:
            raise RuntimeError('模型帧长与音素表不一致')
        # 开头留约 55 毫秒辅音缓冲，句尾保留标点的短暂释放。英文末尾会多出空白。
        head = max(0, int(lengths[0]*600) - 1320)
        end = int(sum(lengths[:-2])*600) + min(1800, int(lengths[-2]*200))
        x = np.asarray(data[head:end], np.float32).copy()
        if not x.size or not np.isfinite(x).all():
            raise ValueError('语音数据无效')
        peak = np.max(np.abs(x))
        content = np.flatnonzero(np.abs(x) > max(peak*.04, .0015))
        if peak < .03 or len(content) == 0 or content[-1]-content[0] < .11*RATE:
            raise ValueError('有效发声过短或过轻')
        x = x[:content[-1]+1500]
        x[:120] *= np.linspace(0, 1, 120)
        x[-480:] *= np.linspace(1, 0, 480)
        rms = np.sqrt(np.mean(x*x))
        signal = x * min(.135/max(.00001, rms), 1.03/max(.00001, peak))
        return np.pad(.93*np.tanh(signal), (550, 1450))


def run(args):
    cache = args.cache
    cache.mkdir(parents=True, exist_ok=True)
    work = {}
    for group, key, item in plan():
        if args.singles and item[0] != 'single':
            continue
        if args.only and group not in args.only:
            continue
        work.setdefault(item, (group, key))
    # 分配缓存去重后的任务。各进程只写自己的分片，临时文件完成后才原子替换。
    queue = sorted(work, key=lambda item: (item[0] != 'en', work[item][0], len(item[1]), item))
    queue = queue[args.shard::args.parts]
    total, skipped, errors = 0, 0, []
    start = time.monotonic()
    tts = model = None
    for n, item in enumerate(queue):
        output = cache/filename(item)
        if output.is_file():
            skipped += 1
            continue
        version = 'v1_0' if item[0] == 'en' else 'v1_1'
        if model != version:
            tts = None  # 切换语言前先释放权重，分片任务不用同时常驻两款模型。
            tts = Narrator(args.models / ('kokoro-multi-lang-' + version))
            model = version
        for factor in (1., .89, .77):
            try:
                wave = tts.generate(item, factor)
                break
            except ValueError:
                continue
        else:
            errors.append(work[item])
            print('需校音', work[item], item, flush=True)
            continue
        tmp = output.with_suffix(f'.{os.getpid()}.tmp')
        sf.write(str(tmp), wave, RATE, format='OGG', subtype='VORBIS', compression_level=.78)
        tmp.replace(output)
        total += 1
        if total % 100 == 0 or total == 1:
            print(f'{n+1}/{len(queue)} 已合成 {total}，复用 {skipped}，用时 {time.monotonic()-start:.1f} 秒', flush=True)
    print(f'完成 {total}，复用 {skipped}，待核对 {len(errors)}')
    if errors:
        raise SystemExit(1)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('models', type=Path)
    parser.add_argument('cache', type=Path)
    parser.add_argument('--only', nargs='+')
    parser.add_argument('--singles', action='store_true', help='仅合成识字课程的独立范读')
    parser.add_argument('--parts', type=int, default=1)
    parser.add_argument('--shard', type=int, default=0)
    opts = parser.parse_args()
    if not 0 <= opts.shard < opts.parts:
        parser.error('分片序号从 0 开始且小于总片数')
    run(opts)
