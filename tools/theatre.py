"""以全新工程构建萤火剧场。运行前用 Unity Hub 安装相应编辑器和 Android Build Support。"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def run(engine, scratch, rules):
    output = ROOT / 'build'
    output.mkdir(exist_ok=True)
    # 部分安卓工具链无法处理带中文的工程路径，统一在 ASCII 临时目录内构建。
    with tempfile.TemporaryDirectory(prefix='firefly-', dir=scratch) as temporary:
        work = Path(temporary).resolve()
        if not str(work).isascii():
            raise SystemExit('请通过 --scratch 指定一个全英文路径的临时目录')
        project = work / 'Theatre'
        for group in ('Assets', 'Packages', 'ProjectSettings'):
            shutil.copytree(ROOT / 'theatre' / group, project / group,
                            ignore=shutil.ignore_patterns('.DS_Store', '*.tmp', '*.bak'))
        log = work / 'unity.log'
        method = 'Prepare' if rules else 'Android'
        try:
            subprocess.run([engine, '-batchmode', '-nographics', '-buildTarget', 'Android',
                            '-projectPath', project, '-logFile', log, '-quit',
                            '-executeMethod', 'Firefly.EditorTools.PackGame.' + method], check=True)
            content = log.read_text(encoding='utf-8', errors='replace')
            checks = ['FIREFLY_RULES_OK', 'FIREFLY_PROJECT_OK']
            if not rules:
                checks += ['FIREFLY_AUDIO_OK', 'FIREFLY_LOCAL_SAVE_OK', 'FIREFLY_ANDROID_OK']
            for check in checks:
                if check not in content:
                    raise RuntimeError(f'未找到验收记录 {check}')
            if not rules:
                apk = project / 'build/theatre.apk'
                home = str(Path.home()).encode('utf-8')
                with zipfile.ZipFile(apk) as package:
                    if len(home) > 3 and home in package.read('lib/arm64-v8a/libil2cpp.so'):
                        raise RuntimeError('原生诊断含本机目录，请使用无个人信息的编辑器安装路径再构建')
                shutil.copyfile(apk, output / 'theatre.apk')
                print('已生成 build/theatre.apk，使用发布密钥重新签名后再分发')
            for line in content.splitlines():
                if line.startswith('FIREFLY_'):
                    print(line)
        finally:
            if log.exists():
                shutil.copyfile(log, output / 'theatre.log')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--unity', default=os.getenv('UNITY', 'Unity'))
    parser.add_argument('--scratch', type=Path)
    parser.add_argument('--rules', action='store_true', help='仅核对所有故事路线，不生成安装包')
    args = parser.parse_args()
    run(args.unity, args.scratch, args.rules)
