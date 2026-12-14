"""Sample the assembled exterior of lada_niva_4x4-2.3mf in game metres.
Run in Blender with -- <path to 3MF>. Only triangle and vertex data is read.
"""
from pathlib import Path
import re
import sys
from zipfile import ZipFile
from mathutils.bvhtree import BVHTree
import numpy as np


def halves(path):
    with ZipFile(path) as archive:
        xml = archive.read('3D/3dmodel.model')
    objects = re.findall(rb'<object [^>]+>(.*?)</object>', xml, re.S)
    if len(objects) != 2:
        raise ValueError('Expected the two print halves of lada_niva_4x4-2.3mf')
    for i, obj in enumerate(objects):
        vertices = np.asarray(re.findall(rb'<vertex x="([^"]+)" y="([^"]+)" z="([^"]+)"', obj), dtype=np.float64)
        faces = np.asarray(re.findall(rb'<triangle v1="(\d+)" v2="(\d+)" v3="(\d+)"', obj), dtype=np.int32)
        if faces.min() < 0 or faces.max() >= len(vertices) or not np.isfinite(vertices).all():
            raise ValueError('Invalid print mesh')
        # Both halves were laid cut-side down. Rejoin using the matching
        # cut contours and centre the two hubs at -1.1 and +1.1 metres.
        v = vertices[:, [1, 2, 0]].copy()
        sign = i * 2 - 1
        v[:, 1] = sign * (v[:, 1] - v[:, 1].min())
        v[:, 2] *= sign
        v[:, 2] -= v[:, 2].min()
        if i:
            v[:, [0, 2]] += (-.07000345, .03005215)
        v[:, 0] -= .03
        v[:, 1] -= (154.8359986 - 98.921997) / 2
        v *= 3.74 / 253.7579956
        v[:, 1] = (v[:, 1] - .08895392) * (2.2 / 2.2204804)
        print('Half', i, 'triangles', len(faces), 'bounds', v.min(axis=0), v.max(axis=0))
        yield BVHTree.FromPolygons(v.tolist(), faces.tolist(), all_triangles=True)


trees = list(halves(sys.argv[sys.argv.index('--') + 1]))


def cast(origin, direction, axis):
    hits = [tree.ray_cast(origin, direction) for tree in trees]
    point = min((h for h in hits if h[0] is not None), key=lambda h: h[3], default=[None])[0]
    return point[axis] if point else 0.


def grid(first, second, sample):
    # 10 mm pitch, store only the positive X half for a symmetrical shell.
    return np.array([[sample(a / 100, b / 100) for b in second] for a in first], dtype=np.float32)


xs, ys, zs = range(86), range(-195, 181), range(30, 162)
top = grid(xs, ys, lambda x, y: cast((x, y, 2.1), (0, 0, -1), 2))
side = grid(ys, zs, lambda y, z: cast((1.3, y, z), (-1, 0, 0), 0))
front = grid(xs, zs, lambda x, z: cast((x, 2.5, z), (0, -1, 0), 1))
rear = grid(xs, zs, lambda x, z: cast((x, -2.5, z), (0, 1, 0), 1))
if not (1.59 < top[0, 145] < 1.61 and .81 < side[195, 40] < .83 and .46 < front[0, 95] < .48):
    raise ValueError('Unrecognised shell dimensions or axle alignment')
np.savez_compressed(Path(__file__).with_name('shell.npz'), top=top, side=side, front=front, rear=rear)
