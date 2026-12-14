"""Normalize the CC0 Mint meshes and bake deformation masks in vertex colours.

Run with Python 3 and NumPy. GLBs in assets/models are game-ready. Raw GLBs go
in build/stock (see CREDITS.md). Use --download to fetch missing originals.
"""
from pathlib import Path
import hashlib
import json
import struct
import sys
import urllib.request

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
# Mint ID, height in metres, longitudinal centre between the ankles / height.
MODELS = {
    "Cow": ("dairy-cow", 1.67, -.177),
    "Goat": ("farm-goat", 1.11, -.103),
    "Dog": ("border-collie-sheepdog", .813, .062),
    "Cat": ("bengal-cat", .414, .048),
    "Goose": ("white-goose", .85, .042),
    "Jersey": ("brown-jersey-cow", 1.74, -.14),
    "Kid": ("brown-goat-kid", 1.11, -.108),
    "Boer": ("boer-goat", 1.11, -.14),
    "Gander": ("farm-goose", .85, -.05),
}
SHA256 = {
    "dairy-cow": "8d62195b458fdb46b902e7fb6dcd4361e726e0979b567e0cddddeb64d689b430",
    "farm-goat": "b1d1bf8008595690f8d826eb398cc79b89e899d147e495b65fe768380ab5a8cf",
    "border-collie-sheepdog": "aaa5aacf23686a779d4151e149ff2c15c922c316d79fceea5a1d45f157755fc2",
    "bengal-cat": "3e6fb95de86381d9e26b18f004f840a1f26a475c5e87afb6736d730db2d52b1e",
    "white-goose": "4d54f59b62413f62dd22a0a796de89d06732742a7d92a96187263b854c2ec7e2",
    "brown-jersey-cow": "6da1faadb777780a63bc41258ff33c5c65d75b984bcf24063cd0bb052aed7a24",
    "brown-goat-kid": "1508c62a53c5630125118933352378d5eacf80194b9e15b70813438d2fabeb80",
    "boer-goat": "ca9e0dc44a839f698c8d709c7f28428fcf00f8c02b06899dd047636c64c3f4fc",
    "farm-goose": "c429436f8eaaf84c9820933e9449da72f0779e28c401c7769df4ee3350d1e404",
}


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def weights(name, points):
    # All measurements here are relative to the height at the horn/ear tip.
    x, y, z = points.T
    width = np.abs(x)
    ear = tail = np.zeros_like(y)
    if name in ("Goose", "Gander"):
        limb = 1-smooth(.09, .205, y)
        neck = smooth(.415, .68, y)
    else:
        if name in ("Cow", "Jersey"):
            neck = smooth(.405, .64, z+(y-.64)*.47)
            ear = smooth(.099, .155, width)*smooth(.79, .84, y)
            # Keep the tail separate from the hocks and the udder.
            base = .453 if name == "Cow" else .384
            tail = smooth(base, base+.033, -z)*(1-smooth(.022, .071, width))
            tail *= 1-smooth(.64, .79, y)
            hip = .56
        elif name in ("Goat", "Boer", "Kid"):
            neck = smooth(.27, .495, z+(y-.59)*.72)
            ear = smooth(.09, .16, width)*smooth(.57, .69, y)
            tail = smooth(.295, .416, -z)*smooth(.44, .54, y)
            hip = .53
        else:
            neck = smooth(.294, .505, z+(y-.59)*.61)
            ear = smooth(.82, .98, y)
            tail = smooth(.415, .554, -z)
            hip = .58
        limb = (1-smooth(.062, hip, y))*smooth(.05, .175, abs(z))
        limb *= smooth(.012, .06, width)*(1-tail)
        ear *= neck
    return np.round(255*np.stack((limb, neck, tail, ear), axis=-1)).astype('u1')


def prepare(name, slug, height, centre):
    raw = ROOT/'build/stock'/(slug+'.glb')
    if not raw.exists() and '--download' in sys.argv:
        url = 'https://mint.gg/free-3d-models/download/'+slug
        raw.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(url, timeout=60) as response:
            raw.write_bytes(response.read())
    src = raw.read_bytes()
    if hashlib.sha256(src).hexdigest() != SHA256[slug]:
        raise ValueError(f'Unexpected file version: {raw}')
    n = struct.unpack_from('<I', src, 12)[0]
    doc = json.loads(src[20:20+n])
    data = bytearray(src[n+28:])
    attrs = doc['meshes'][0]['primitives'][0]['attributes']
    pos = doc['accessors'][attrs['POSITION']]
    view = doc['bufferViews'][pos['bufferView']]
    v = np.ndarray((pos['count'], 3), '<f4', buffer=data,
                   offset=view.get('byteOffset', 0)+pos.get('byteOffset', 0),
                   strides=(view.get('byteStride', 12), 4))
    v[:, 1] -= v[:, 1].min()
    v /= v[:, 1].max()
    v[:, 2] -= centre
    masks = weights(name, v).tobytes()
    v *= height
    pos['min'], pos['max'] = v.min(0).tolist(), v.max(0).tolist()
    attrs['COLOR_0'] = len(doc['accessors'])
    doc['accessors'].append(dict(bufferView=len(doc['bufferViews']), componentType=5121,
                                 type='VEC4', count=len(v), normalized=True))
    doc['bufferViews'].append(dict(buffer=0, byteLength=len(masks),
                                   byteOffset=len(data), target=34962))
    data = data + masks
    doc['buffers'][0]['byteLength'] = len(data)
    for image in doc['images']:
        image['name'] = name+'_'+image['name']
    doc['asset']['copyright'] = 'Mint CC0 1.0, https://mint.gg/free-3d-models/'+slug
    meta = json.dumps(doc, separators=(',', ':')).encode()
    meta += b' '*(-len(meta) % 4)
    head = struct.pack('<4sIII4s', b'glTF', 2, 28+len(meta)+len(data), len(meta), b'JSON')
    output = ROOT/'assets/models'/(name+'.glb')
    output.write_bytes(head+meta+struct.pack('<I4s', len(data), b'BIN\0')+data)
    print(name, len(v), 'vertices')


if __name__ == '__main__':
    for key, args in MODELS.items():
        prepare(key, *args)
