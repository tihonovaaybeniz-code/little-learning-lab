"""分科导出 Godot 安卓安装包，在 build 下生成对齐的未签名版本。"""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

import fetch_voice

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
NATIVE = TOOLS / 'android'
VERSION, CODE = '1.0.0', 1
APPS = {'paint': '小芽彩虹画室', 'math': '小芽数学乐园', 'english': '小芽英语小镇', 'post': '小芽识字邮局', 'cloud': '云朵花信'}
MODULES = {
    'paint': ('keepsake', 'Keepsake'), 'english': ('echo', 'EchoMic'), 'post': ('voice', 'WishMic')
}


def template_for(app, tmp, template, sdk, dependencies):
    if app not in MODULES:
        return template
    module, main = MODULES[app]
    src = NATIVE / module
    compiled, dex = tmp / 'compiled', tmp / 'dex'
    compiled.mkdir()
    dex.mkdir()
    lib = sdk / 'platforms/android-36/android.jar'
    extra = []
    if app == 'post':
        fetch_voice.verify(dependencies)
        extra.append(dependencies / 'kws-api.jar')
    classpath = os.pathsep.join(map(str, [lib] + extra))
    javac = Path(os.environ['JAVA_HOME']) / 'bin' / ('javac.exe' if os.name == 'nt' else 'javac')
    d8 = sdk / 'build-tools/36.0.0' / ('d8.bat' if os.name == 'nt' else 'd8')
    subprocess.run([javac, '-encoding', 'UTF-8', '--release', '8', '-classpath', classpath,
                    '-d', compiled, *sorted(src.glob('*.java'))], check=True)
    subprocess.run([d8, '--release', '--min-api', '24', '--lib', lib, '--output', dex,
                    *extra, *sorted(compiled.rglob('*.class'))], check=True)
    if len(list(dex.glob('*.dex'))) != 1:
        raise RuntimeError('安卓扩展应只有一份 DEX')
    payload = (dex / 'classes.dex').read_bytes()
    entrance = f'Lorg/littlelearninglab/{module}/{main};'.encode()
    if entrance not in payload:
        raise ValueError(f'安卓入口缺失 {main}')
    output = tmp / 'template.apk'
    # 只写入临时模板，应用间不共用 DEX，保留官方模板本身。
    with zipfile.ZipFile(template) as source, zipfile.ZipFile(output, 'w') as dest:
        if 'classes.dex' not in source.namelist() or 'classes2.dex' in source.namelist():
            raise ValueError('请指定原版 Godot 4.8 标准安卓模板')
        for info in source.infolist():
            name = info.filename.upper()
            if name.startswith('META-INF/') and name.endswith(('.RSA', '.DSA', '.SF', '.MF', '.EC')):
                continue
            dest.writestr(info, source.read(info))
        dest.writestr(zipfile.ZipInfo('classes2.dex'), payload)
        if app == 'post':
            for abi in fetch_voice.ABIS:
                path = dependencies / abi / fetch_voice.JNI
                dest.write(path, f'lib/{abi}/{path.name}')
            for name in ('encoder.onnx', 'decoder.onnx', 'joiner.onnx', 'tokens.txt'):
                dest.write(dependencies / 'zh' / name, 'assets/wish_voice/' + name)
            dest.write(src / 'neutral.txt', 'assets/wish_voice/neutral.txt')
    return output


def stage_for(app, stage):
    # 防止开发环境的临时脚本、存档、其他科目的素材混入分包。
    source = ROOT / (app if app in ('cloud', 'post') else 'islands')
    groups = {
        'post': ['art', 'audio', 'fonts', 'groups', 'licenses', 'sheets', 'src', 'voice'],
        'cloud': ['assets', 'levels', 'scenes', 'src']
    }.get(app, ['common', 'cast', 'islets', app])
    allowed = {'.png', '.webp', '.jpg', '.svg', '.ttf', '.gd', '.gdshader', '.tscn', '.ogg',
               '.uid', '.json', '.txt', '.bin', '.import', '.glb'}

    def ignore(directory, items):
        return {name for name in items if name.startswith('.') or
                (not (Path(directory) / name).is_dir() and Path(name).suffix not in allowed)}

    stage.mkdir()
    for group in groups:
        shutil.copytree(source / group, stage / group, ignore=ignore)
    if app == 'paint':
        shutil.copyfile(NATIVE / 'keepsake/keepsake.gd', stage / 'paint/prints/keepsake.gd')
    origin = (source / 'project.godot').read_text(encoding='utf-8')
    if app not in ('cloud', 'post'):
        (stage / 'config.json').write_text(json.dumps({'subject': app}) + '\n', encoding='utf-8')
        origin = origin.replace('config/name="小芽成长乐园"', f'config/name="{APPS[app]}"\n'
                                'config/use_custom_user_dir=true\n'
                                f'config/custom_user_dir_name="LittleLab_{app}"\n'
                                f'config/icon="res://{app}/icon.png"')
    if f'config/name="{APPS[app]}"' not in origin or f'config/version="{VERSION}"' not in origin:
        raise ValueError('游戏名称或版本与工程不符')
    (stage / 'project.godot').write_text(origin, encoding='utf-8')
    if app != 'cloud':
        shutil.copyfile(NATIVE / 'icons' / f'{app}.svg', stage / 'mono.svg')
    color = {'cloud': '#ebedff', 'post': '#a8eaff'}.get(app, '#fff4d7')
    (stage / 'launch.svg').write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432">'
        f'<rect width="432" height="432" fill="{color}"/></svg>\n', encoding='utf-8')
    if app == 'cloud':
        count = len(json.loads((TOOLS / 'speech/text/cloud.json').read_text(encoding='utf-8')))
        if len(list((stage / 'assets/voice').glob('*.ogg'))) != count:
            raise FileNotFoundError('云朵花信的语音不完整')
        return
    for audio in (('voice/area01.bin', 'src/voice_map.json') if app == 'post' else
                  (app + '/voice/index.json', app + '/voice/lines.bin')):
        if not (stage / audio).is_file():
            raise FileNotFoundError(f'未找到语音 {audio}，请确认已取回完整资源')


def preset_for(app, template, debug):
    post = app == 'post'
    icon = 'res://' + ('art' if post else app) + '/icon.png'
    color = 'Color(0.658824,0.917647,1,1)' if post else 'Color(1,0.956863,0.843137,1)'
    foreground, monochrome = icon, 'res://mono.svg'
    if app == 'cloud':
        icon = 'res://assets/icons/post.png'
        color = 'Color(0.92,0.93,1,1)'
        foreground, monochrome = 'res://assets/icons/launcher.svg', 'res://assets/icons/mono.svg'
    return f'''[preset.0]
name="Android"
platform="Android"
runnable=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="*.json,*.txt,*.bin"
exclude_filter="qa/*"
export_path="../app.apk"
script_export_mode=2

[preset.0.options]
custom_template/debug={json.dumps(debug.as_posix(), ensure_ascii=False)}
custom_template/release={json.dumps(template.as_posix(), ensure_ascii=False)}
gradle_build/use_gradle_build=false
gradle_build/export_format=0
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code={CODE}
version/name="{VERSION}"
package/unique_name="org.littlelearninglab.{app}"
package/name="{APPS[app]}"
package/signed=false
package/app_category=2
package/enable_backup=false
screen/immersive_mode=true
screen/edge_to_edge=true
screen/background_color={color}
splash_screen/disable_godot_boot_splash=true
splash_screen/icon="{icon}"
splash_screen/background_color={color}
permissions/internet=false
permissions/record_audio={"true" if app in ("english", "post") else "false"}
launcher_icons/main_192x192="{icon}"
launcher_icons/adaptive_foreground_432x432="{foreground}"
launcher_icons/adaptive_background_432x432="res://launch.svg"
launcher_icons/adaptive_monochrome_432x432="{monochrome}"
screen/support_small=true
screen/support_normal=true
screen/support_large=true
screen/support_xlarge=true
'''


def build(app, args):
    templates = Path(os.environ['GODOT_TEMPLATES']).expanduser().resolve()
    sdk = Path(os.environ['ANDROID_HOME']).expanduser().resolve()
    base = templates / 'android_release.apk'
    debug = templates / 'android_debug.apk'
    for path in (base, debug, sdk / 'platforms/android-36/android.jar'):
        if not path.is_file():
            raise FileNotFoundError(path)
    output = ROOT / 'build'
    output.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as temp:
        tmp = Path(temp)
        template = template_for(app, tmp, base, sdk, args.voice_dir)
        stage = tmp / 'game'
        stage_for(app, stage)
        (stage / 'export_presets.cfg').write_text(preset_for(app, template, debug), encoding='utf-8')
        command = [args.godot, '--headless', '--path', stage]
        apk = tmp / 'app.apk'
        subprocess.run(command + ['--editor', '--import'], check=True)
        subprocess.run(command + ['--export-release', 'Android', apk], check=True)
        # Godot 把主题图标替换到默认入口，原资源表仍会按旧名查找同一份 XML。
        # 仅对未签名包补回模板原件，然后统一对齐，避免资源表指向不存在的文件。
        themed = 'res/mipmap-anydpi-v26/themed_icon.xml'
        with zipfile.ZipFile(apk, 'a') as pkg, zipfile.ZipFile(template) as original:
            if themed not in pkg.namelist() and themed in original.namelist():
                content = original.read(themed)
                if pkg.read('res/mipmap-anydpi-v26/icon.xml') != content:
                    raise ValueError('主题图标与模板不一致，请检查导出设置')
                pkg.writestr(themed, content)
        align = sdk / 'build-tools/36.0.0' / ('zipalign.exe' if os.name == 'nt' else 'zipalign')
        result = tmp / 'aligned.apk'
        subprocess.run([align, '-P', '16', '4', apk, result], check=True)
        subprocess.run([align, '-c', '-P', '16', '4', result], check=True)
        with zipfile.ZipFile(result) as package:
            files = set(package.namelist())
            if package.testzip() or ('classes2.dex' in files) != (app in MODULES):
                raise RuntimeError('安装包结构不完整')
            if any(f.startswith(('assets/qa/', 'assets/.git/')) for f in files):
                raise ValueError('混入非发行目录')
            if app == 'post':
                required = {'assets/wish_voice/' + f for f in ('encoder.onnx', 'joiner.onnx',
                            'decoder.onnx', 'tokens.txt', 'neutral.txt')}
                required.update('lib/' + abi + '/' + fetch_voice.JNI for abi in fetch_voice.ABIS)
                required.update({'assets/voice/area01.bin', 'assets/voice/area30.bin', 'assets/src/voice_map.json'})
            elif app == 'cloud':
                required = {'assets/levels/journey.json', 'assets/assets/fonts/noto-OFL.txt'}
            else:
                required = {'assets/' + app + '/voice/' + f for f in ('index.json', 'lines.bin', 'expression.json')}
            if required - files:
                raise RuntimeError(f'缺少内容 {required - files}')
        destination = output / f'{app}-unsigned.apk'
        result.replace(destination)
        print('完成未签名包', destination, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apps', nargs='+', choices=APPS)
    parser.add_argument('--godot', default=os.getenv('GODOT', 'godot'))
    parser.add_argument('--voice-dir', type=Path, default=fetch_voice.CACHE,
                        help='先运行 python3 tools/fetch_voice.py 取得中文跟读依赖')
    options = parser.parse_args()
    for name in options.apps:
        build(name, options)
