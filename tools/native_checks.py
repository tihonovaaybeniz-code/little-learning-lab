"""只使用内存样本的安卓扩展检查。无设备、麦克风或相册访问。"""
import json
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'tools/android'


def run():
    code = ['echo/EchoTurn.java', 'keepsake/Album.java', 'keepsake/Picture.java',
            'voice/ReadingTable.java', 'voice/SpeechWindow.java', 'voice/Syllable.java']
    with tempfile.TemporaryDirectory() as work:
        subprocess.run(['javac', '-encoding', 'UTF-8', '--release', '8', '-d', work,
                        *(SRC / name for name in code), *sorted((SRC / 'checks').glob('*.java'))], check=True)
        cards = json.loads((ROOT / 'post/src/journey.json').read_text(encoding='utf-8'))['cards']
        readings = ''.join(f"{item['c']}\t{item['py']}\t{item['sound']}\n" for item in cards)
        for name in ('echo.EchoTurnCheck', 'keepsake.DesktopCheck', 'voice.ReadingCheck'):
            subprocess.run(['java', '-Djava.awt.headless=true', '-Dfile.encoding=UTF-8', '-cp', work,
                            'org.littlelearninglab.' + name],
                           input=readings.encode('utf-8') if name.startswith('voice.') else b'',
                           check=True, timeout=60)


if __name__ == '__main__':
    run()
