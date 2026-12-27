"""用卡片的带调拼音合成单音节。单字范读共用相同的起音策略，读数课可直接复用。"""
from pathlib import Path

import numpy as np

from prepare import load


def render_word(model, word, profile):
    speaker, speed, prefix, suffix, buffer_ms = profile[:5]
    phonemes = model.reader.solo[word]
    # 少数单字孤立合成时会吞掉声母。先带一个引导字合成，再按时标只保留目标字。
    prompt = profile[5] if len(profile) > 5 else ''
    lead = phonemes if prompt == '@' else model.reader.solo.get(prompt, model.reader.zh.get(prompt, []))
    prefix = lead + list(prefix)
    phones = prefix + phonemes + list(suffix)
    inputs = {
        'tokens': np.array([[0] + [model.tokens[x] for x in phones] + [0]], dtype=np.int64),
        'style': model.voices[speaker, len(phones)-1][None, :],
        'speed': np.array([speed], dtype=np.float32)
    }
    signal, sizes = model.model.run(None, inputs)
    if len(signal) != 600 * sum(sizes) or len(sizes) != len(phones)+2:
        raise ValueError('范读音素时长不符')
    # 短音节的擦音和塞擦音常早于模型标注的起点。留出辅音，再淡入以避开前导声。
    start = int(sum(sizes[:1+len(prefix)])) * 600 - int(24*buffer_ms)
    end = int(sum(sizes[:1+len(prefix)+len(phonemes)])) * 600 + 1950
    x = signal[max(0, start):end].copy()
    if not np.isfinite(x).all() or len(x) < 4500 or np.max(np.abs(x)) < .045:
        raise ValueError('单音节发声过短或过轻')
    x[:380] *= np.linspace(0., 1., 380)
    x[-490:] *= np.linspace(1., 0., 490)
    gain = min(.135 / max(.00001, np.sqrt(np.mean(x*x))), 1.03 / max(.00001, np.max(np.abs(x))))
    wave = np.pad(.93*np.tanh(x*gain), (650, 1450))
    if len(profile) == 7:
        # 个别字末尾有模型多发的一小段音，用单独校听过的采样点淡出。
        end_sample = profile[6]
        if not 4800 < end_sample < len(wave):
            raise ValueError('收音范围不符')
        wave = wave[:end_sample]
        wave[-1080:] *= np.linspace(1., 0., 1080)
        wave = np.pad(wave, (0, 2400))
    return wave


def profiles():
    return load(Path(__file__).parent / 'text/readings.json')
