"""在独立临时目录运行游戏状态与输入检查。关闭渲染循环，不使用玩家存档。"""
import argparse
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TEMP = ROOT / '.build' / 'flows'
OPTIONS = ('paint', 'math', 'english', 'cloud', 'post', 'trip', 'stories')


def cases(names, full):
    for name in names:
        if name in ('paint', 'math', 'english'):
            yield 'islands', 'res://qa/flow.gd', ['subject=' + name], '检查 ', 240
        elif name == 'cloud':
            yield name, 'res://checks/logic.gd', [], 'LOGIC_CHECK', 180
            yield name, 'res://checks/continuity.gd', [], 'CONTINUITY_CHECK', 180
            for course in range(4 if full else 1):
                yield name, 'res://checks/gameplay.gd', ['--course=' + str(course)], 'INPUT_OK', 360
        else:
            args = ['--audit']
            if name != 'post':
                args.append('--' + name)
                if full:
                    args.append('--all')
            yield 'post', '', args, {'post': 'AUDIT checks=', 'trip': 'VOYAGE checks=',
                                     'stories': 'STORIES checks='}[name], 1200


def complete(success, args, log):
    # 退出码为 0 也可能只走了首组。只接受已结束且覆盖范围与命令相符的摘要。
    if success == '检查 ':
        return bool(re.search(r'^检查 [1-9]\d* 项，问题 0$', log, re.M))
    for summary in log.splitlines():
        if not summary.startswith(success):
            continue
        numbers = {k: int(v) for k, v in re.findall(r'\b(\w+)=(\d+)\b', summary)}
        if success == 'INPUT_OK':
            route = int(args[0].split('=')[1])
            return numbers.get('route') == route and numbers.get('episodes') == numbers.get('rewards') == 26
        if success in ('LOGIC_CHECK', 'CONTINUITY_CHECK'):
            return numbers.get('errors') == 0 and numbers.get('assertions', 0) > 0
        if numbers.get('failures') != 0 or numbers.get('checks', 0) < 1:
            return False
        if '--all' in args:
            count = 'learned' if '--trip' in args else 'actions'
            return numbers.get('groups') == 300 and numbers.get(count) == 1200
        return True
    return False


def run(app, script, args, success, timeout, engine):
    TEMP.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=TEMP) as sandbox:
        env = dict(os.environ, HOME=sandbox, XDG_DATA_HOME=sandbox, XDG_CONFIG_HOME=sandbox,
                   XDG_CACHE_HOME=sandbox, APPDATA=sandbox, LOCALAPPDATA=sandbox)
        command = [engine, '--headless', '--disable-render-loop', '--audio-driver', 'Dummy',
                   '--path', ROOT / app]
        if script:
            command.extend(['--script', script])
        command += ['--', *args]
        print('检查', app, script, ' '.join(args), flush=True)
        result = subprocess.run(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                encoding='utf-8', errors='replace', timeout=timeout)
        log = result.stdout
        errors = re.search(r'ERROR:|SCRIPT ERROR|失败 |缺少离线语音|未生成旁白|failures=[1-9]|errors=[1-9]',log)
        if result.returncode or errors or not complete(success, args, log):
            print(log)
            raise SystemExit('检查未通过')
        for line in log.splitlines():
            if success in line or 'WARNING:' in line or ' 岛 ' in line:
                print(line, flush=True)


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('games', choices=OPTIONS, nargs='+')
    parser.add_argument('--full', action='store_true', help='覆盖花信四种组合以及识字全部故事和字卡')
    parser.add_argument('--godot', default=os.getenv('GODOT','godot'))
    opts = parser.parse_args()
    for case in cases(opts.games, opts.full):
        run(*case, opts.godot)
