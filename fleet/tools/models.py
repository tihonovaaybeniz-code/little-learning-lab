"""把游戏中的原始网格导出为可在 Blender 中编辑的二进制 glTF，保留顶点色和运动部件。"""
import json
from pathlib import Path
from struct import pack
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

import numpy as np


root = Path(__file__).resolve().parents[1]
src = root / 'build/baker'
out = root / 'build/glb'
art = root / 'build'
out.mkdir(exist_ok=True, parents=True)
art.mkdir(exist_ok=True, parents=True)
parts = ['车体', '滚轮', '转动部件', '升降部件', '转子', '伸缩部件']


def quaternion(axis, degrees):
    axis = np.asarray(axis)
    angle = np.deg2rad(degrees).reshape((-1, 1)) * .5
    return np.hstack((np.sin(angle) * axis / np.linalg.norm(axis), np.cos(angle)))


def export(vid, name):
    data = np.fromfile(src / f'{vid}.mesh', dtype='<f4').reshape((-1, 9))
    nodes = [{'name': name, 'children': []}]
    anim = {'name': '车车展示', 'channels': [], 'samplers': []}
    blob = bytearray()
    views, accessors, meshes = [], [], []
    pivot = (data[:, :3].min(axis=0) + data[:, :3].max(axis=0)) * .5
    pivot[1] = data[:, 1].min()

    def add(array, kind='VEC3', target=None, bounds=False):
        index = kind == 'INDICES'
        arr = np.asarray(array, dtype='<u2' if index else '<f4')
        view = dict(buffer=0, byteOffset=len(blob), byteLength=arr.nbytes)
        if target:
            view['target'] = target
        acc = dict(bufferView=len(views), componentType=5123 if index else 5126,
                   count=len(arr), type='SCALAR' if index else kind)
        if bounds:
            acc.update(min=np.atleast_1d(arr.min(axis=0)).tolist(),
                       max=np.atleast_1d(arr.max(axis=0)).tolist())
        views.append(view)
        accessors.append(acc)
        blob.extend(arr.tobytes())
        blob.extend(bytes(-len(blob) % 4))
        return len(accessors)-1

    def animate(index, path, values):
        channel = dict(sampler=len(anim['samplers']), target=dict(node=index, path=path))
        anim['channels'].append(channel)
        anim['samplers'].append(dict(input=time_id, interpolation='LINEAR',
                                     output=add(values, 'VEC4' if path == 'rotation' else 'VEC3')))

    frames = np.linspace(0, 1, 49)
    time_id = add(frames*2.16, 'SCALAR', bounds=True)
    wave = .5 - .5*np.cos(2*np.pi*frames)
    animate(0, 'rotation', quaternion([0, 1, 0], 8*np.sin(2*np.pi*frames)))
    geom = np.loadtxt(src / f'{vid}.parts', delimiter=',', ndmin=2)
    assert sum(geom[:, 1]) == len(data)
    triangle_count = 0
    for row in geom:
        first, count, motion = map(int, row[:3])
        center, axis, angle = row[3:6], row[6:9], row[9]
        block = data[first:first+count].copy()
        block[:, :3] -= center
        block[:, 6:] = np.power(np.clip(block[:, 6:], 0, 1), 2.22)
        # 移除封口时退化的三角形，按顶点法线统一正面绕序。
        faces = block.reshape((-1, 3, 9))
        a, b, c = faces[:, 0, :3], faces[:, 1, :3], faces[:, 2, :3]
        normal = np.cross(b-a, c-a)
        reverse = np.sum(normal * faces[:, :, 3:6].mean(axis=1), axis=1) < 0
        faces[reverse] = faces[reverse][:, [0, 2, 1]]
        faces = faces[np.linalg.norm(normal, axis=1) > 1e-10]
        triangle_count += len(faces)
        unique, idx = np.unique(faces.reshape((-1, 9)), axis=0, return_inverse=True)
        assert 0 < len(unique) < 65535
        prim = dict(attributes=dict(POSITION=add(unique[:, :3], target=34962, bounds=True),
                                    NORMAL=add(unique[:, 3:6], target=34962),
                                    COLOR_0=add(unique[:, 6:], target=34962)),
                    indices=add(idx.ravel(), 'INDICES', 34963), material=0)
        key = len(nodes)
        label = f'{name}·{parts[motion]}{key}'
        translation = center - pivot
        nodes[0]['children'].append(key)
        nodes.append(dict(name=label, mesh=len(meshes), translation=translation.tolist()))
        meshes.append(dict(name=label, primitives=[prim]))
        if motion in (1, 2, 4):
            degrees = frames * angle if motion != 2 else wave * angle
            animate(key, 'rotation', quaternion(axis, degrees))
        elif motion in (3, 5):
            animate(key, 'translation', translation + wave[:, None]*angle*axis)
    material = dict(name='玩具漆面', doubleSided=True,
                    pbrMetallicRoughness=dict(roughnessFactor=.4, metallicFactor=.035))
    gltf = dict(asset=dict(version='2.0', generator='Windmill Fleet'), scene=0,
                scenes=[dict(name=name, nodes=[0])], materials=[material],
                animations=[anim], nodes=nodes, meshes=meshes, accessors=accessors,
                buffers=[dict(byteLength=len(blob))], bufferViews=views)
    encoded = json.dumps(gltf, ensure_ascii=False, separators=(',', ':'), allow_nan=False).encode()
    encoded += b' '*(-len(encoded) % 4)
    size = 28+len(encoded)+len(blob)
    binary = (pack('<4sIII4s', b'glTF', 2, size, len(encoded), b'JSON') +
              encoded + pack('<I4s', len(blob), b'BIN\0') + blob)
    (out / f'{vid+1:02d}-{name}.glb').write_bytes(binary)
    return binary, triangle_count, len(geom)


if __name__ == '__main__':
    fleet = (root/'app/src/main/assets/fleet.txt').read_text().splitlines()
    assert len(fleet) == 96
    total_faces = total_parts = 0
    with ZipFile(art/'风车岛三维模型.zip', 'w') as archive:
        for filename, data in [
            ('LICENSE', (root.parent / 'LICENSE').read_bytes()),
            ('说明.txt', ('风车岛小车队 · 96 个交通工具模型\n'
                         '请使用支持 glTF 2.0 的工具打开 GLB。运动部件和车身分开保存。\n'
                         '模型和导出代码按随附的 MIT 许可开放。\n'
                         'https://github.com/tihonovaaybeniz-code/little-learning-lab\n').encode('utf-8'))
        ]:
            entry = ZipInfo('风车岛三维模型/' + filename)
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data, compress_type=ZIP_DEFLATED)
        for i, row in enumerate(fleet):
            name = row.split('|')[0]
            model, n, k = export(i, name)
            entry = ZipInfo(f'风车岛三维模型/{i+1:02d}-{name}.glb')
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, model, compress_type=ZIP_DEFLATED, compresslevel=7)
            total_faces += n
            total_parts += k
    print('导出 96 种交通工具，共', total_parts, '个独立部件，', total_faces, '个三角形。')
