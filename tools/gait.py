"""Retarget 100STYLE Neutral to Driver.glb. See CREDITS.md for attribution."""
import hashlib
import json
from pathlib import Path
import struct
import numpy as np

BUILD = Path("build/walk")
MODEL = Path("assets/models/Driver.glb")
HASHES = {
    "FW": "2f28800baa299547c42c257d1c926172542a1e69b46a3d3e6aa0aded0e9b40f6",
    "ID": "71aead2e3246bdb47a5b839cb3e60e0574e9a1a046c071cc147e2922a35f259f",
}


def turn(axis, angle):
    c, s = np.cos(angle), np.sin(angle)
    a, b = (axis+1) % 3, (axis+2) % 3
    r = np.zeros(c.shape + (3, 3))
    r[..., axis, axis] = 1
    r[..., a, a] = r[..., b, b] = c
    r[..., b, a], r[..., a, b] = s, -s
    return r


def capture(key):
    raw = (BUILD / f"Neutral_{key}.bvh").read_bytes()
    assert hashlib.sha256(raw).hexdigest() == HASHES[key]
    header, data = raw.decode().split("MOTION")
    count, dt, rows = data.strip().split("\n", 2)
    assert abs(float(dt.split()[-1]) - 1/60) < 1e-6
    frame = np.fromstring(rows, sep=" ").reshape(int(count.split()[-1]), -1)
    stack, r, p = [], {}, {}
    cursor = 3
    for line in header.splitlines():
        words = line.split()
        if words[0] in ("ROOT", "JOINT", "End"):
            stack.append(words[1])
        elif words[0] == "}":
            stack.pop()
        elif words[0] == "OFFSET":
            offset = np.array(words[1:], dtype=float)
        elif words[0] == "CHANNELS":
            assert words[-3:] == ["Yrotation", "Xrotation", "Zrotation"]
            name = stack[-1]
            y, x, z = np.radians(frame[:, cursor:cursor+3].T)
            cursor += 3
            local = turn(1, y) @ turn(0, x) @ turn(2, z)
            if len(stack) == 1:
                r[name], p[name] = local, frame[:, :3]
            else:
                parent = stack[-2]
                r[name] = r[parent] @ local
                p[name] = p[parent] + r[parent] @ offset
    return r, p


def skeleton():
    buf = MODEL.read_bytes()
    nodes = json.loads(buf[20:20+struct.unpack_from("<I", buf, 12)[0]])["nodes"]
    by_name = {n["name"]: n for n in nodes}
    rest, parents, offsets = {}, {}, {}

    def visit(name, parent=None):
        joint = by_name[name]
        x, y, z, w = joint.get("rotation", [0, 0, 0, 1])
        k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
        local = np.eye(3) + 2 * (w*k + k@k) / (x*x+y*y+z*z+w*w)
        parents[name] = parent
        rest[name] = rest.get(parent, np.eye(3)) @ local
        offsets[name] = np.array(joint.get("translation", [0, 0, 0]))
        for i in joint.get("children", []):
            visit(nodes[i]["name"], name)

    visit("hips")
    return rest, parents, offsets

def transposed(a):
    return a.swapaxes(-1, -2)


def normalize(v):
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def quaternion(m):
    # Largest eigenvector of the symmetric matrix gives the closest unit
    # quaternion, including rotations through pi and blended loop endpoints.
    k = np.empty((len(m), 4, 4))
    trace = m.trace(axis1=1, axis2=2)
    k[:, :3, :3] = m + transposed(m) - np.eye(3) * trace[:, None, None]
    k[:, 3, 3] = trace
    k[:, 3, :3] = (m - transposed(m))[:, [2, 0, 1], [1, 2, 0]]
    q = np.linalg.eigh(k, UPLO="L")[1][:, :, -1]
    flips = np.sum(q[1:] * q[:-1], axis=1) < 0
    q[1:] *= np.cumprod(np.where(flips, -1, 1))[:, None]
    return q


def clear_legs(world, parents, offsets, suffix, sign):
    # The capture actor has a different shoulder width. Check fingertips
    # against the thigh at the same height and ease the whole arm outward
    # before contact. Pivot at the shoulder to preserve segment lengths.
    points = {"hips": np.zeros_like(world["hips"][:, :, 0])}
    arm = []
    for name in parents:
        if name not in world or name == "hips":
            continue
        parent = parents[name]
        points[name] = points[parent] + world[parent] @ offsets[name]
        if parent == "shoulder"+suffix or parent in arm:
            arm.append(name)

    hip = points["thigh"+suffix]
    leg = points["calf"+suffix] - hip
    shoulder = points["upperarm"+suffix]
    correction = np.zeros(len(hip))
    for finger in ("thumb", "index", "middle", "ring", "pinky"):
        name = finger+"_03"+suffix
        tip = points[name] + .022 * world[name][:, :, 1]
        delta = tip - hip
        delta -= leg * (delta[:, 1]/leg[:, 1])[:, None]
        limit = np.sqrt(np.maximum(.108**2 - delta[:, 2]**2, 0))
        correction = np.maximum(correction, (limit - sign*delta[:, 0]) /
                                (shoulder[:, 1] - tip[:, 1]))
    window = np.hanning(15)
    smooth = np.convolve(np.pad(correction, 7, mode="edge"), window/window.sum(), "valid")
    adjust = turn(2, sign * smooth)
    for name in arm:
        world[name] = adjust @ world[name]


def retarget(key, start, end, blend):
    rest, parents, offsets = skeleton()
    rot, pos = capture(key)
    moving = key == "FW"
    length = end - start
    frames = np.arange(start-blend, end+blend+1)
    travel = pos["Hips"][end] - pos["Hips"][start]
    front = travel if moving else rot["Hips"][frames, :, 2].mean(0)
    align = turn(1, -np.arctan2(front[0], front[2]))
    r = {name: align @ m[frames] for name, m in rot.items()}
    path = (pos["Hips"][frames] - pos["Hips"][start]) @ align.T
    path -= (frames-start)[:, None] / length * (align @ travel)
    path -= path.mean(0)
    root = path * .00935
    if moving:
        # Keep the lateral weight transfer but discard the slight curve
        # of the walk through the capture space.
        root[:, 0] -= np.convolve(np.pad(root[:, 0], 40, mode="edge"),
                                  np.ones(81)/81, mode="valid")
        root[:, 2] *= 1.15

    # Map global rotations first. Both rigs face +Z, but the actor's arms
    # start in a T pose, while the mesh has an A pose and local +Y bones.
    world = {}
    for target, source in [("hips", "Hips"), ("spine", "Chest"),
                           ("spine1", "Chest2"), ("chest", "Chest4"),
                           ("neck", "Neck"), ("head", "Head")]:
        world[target] = r[source] @ rest[target]
    world["neck"] = world["neck"] @ turn(0, -.325)
    world["head"] = world["head"] @ turn(0, -.305)

    for side, s in (("Left", 1), ("Right", -1)):
        suffix = "_" + side[0]
        def joint(name):
            return r[side+name]

        def arm(name, flex, twist, inward):
            # Preserve the measured swing and lateral motion, compensating
            # for different wrist markers and the mesh's thumb axis (+Z).
            y = (turn(0, flex) @ joint(name))[:, :, 0].T * s
            y[0] -= s * inward
            y = normalize(y.T)
            x = normalize(np.cross(y, world["chest"][:, :, 2]))
            return np.stack((x, y, np.cross(x, y)), axis=-1) @ turn(1, s*twist)

        collar = "shoulder"+suffix
        world[collar] = joint("Collar") @ rest[collar]
        flex = (.175 if moving else .208) + .14 * joint("Elbow")[:, 2, 0] * s
        world["upperarm"+suffix] = arm("Shoulder", flex, .04, -.051)
        world["forearm"+suffix] = arm("Elbow", -flex-.048, .17, .095)
        hand = "hand"+suffix
        world[hand] = arm("Wrist", -.09, .29, .20)

        # The recordings end at the wrists. Relax fingers toward the palm
        # in a progressively deeper curve from index to little finger.
        swing = world["forearm"+suffix][:, 2, 1]
        for finger, bend, spread in (("index", .82, -.064),
                                     ("middle", 1., -.025),
                                     ("ring", 1.12, .036),
                                     ("pinky", 1.23, .11),
                                     ("thumb", .58, -.21)):
            for i, amount in enumerate((.32, .39, .20), 1):
                name = f"{finger}_0{i}{suffix}"
                parent = parents[name]
                local = rest[parent].T @ rest[name]
                if i == 1:
                    local = turn(0, spread) @ local
                    if finger == 'thumb':
                        local = turn(2, .22 * s) @ local
                curl = -bend * (1 + .21 * swing) * amount
                world[name] = world[parent] @ local @ turn(0, curl)

        # Lengthen the stride for the driver's pace, turning both leg
        # segments together to retain the captured knee bend.
        delta = (pos[side+"Ankle"][frames] - pos["Hips"][frames]) @ align.T
        stride = turn(0, -.15 * np.arctan2(delta[:, 2], -delta[:, 1])) if moving else np.eye(3)
        for target, source in (("thigh", "Hip"), ("calf", "Knee"),
                               ("foot", "Ankle"), ("toe", "Toe")):
            name = target+suffix
            world[name] = joint(source) @ rest[name]
            if target in ("thigh", "calf"):
                stance = stride if moving else turn(2, s * .033)
                world[name] = stance @ world[name]

        clear_legs(world, parents, offsets, suffix, s)

    # Recompute sole height on the target skeleton, accounting for the roll
    # from heel to toe, so a change of leg proportions doesn't lift both feet.
    points = {"hips": np.zeros_like(root)}
    soles = []
    for side in ("_L", "_R"):
        for seg in ("thigh", "calf", "foot", "toe"):
            name = seg+side
            parent = parents[name]
            points[name] = points[parent] + world[parent] @ offsets[name]
        for name, contact in (("foot", [0, -.081, -.048]),
                              ("toe", [0, -.021, .055]),
                              ("toe", [0, -.021, 0])):
            bone = name+side
            sole = points[bone] + world[bone] @ (rest[bone].T @ contact)
            soles.append(sole[:, 1])
    root[:, 1] = -np.min(soles, axis=0)

    def cycle(keys):
        # Cross-fade around both sides of the cut, then sample at 30 Hz.
        t = np.linspace(0., 1., 2*blend+1)[:, None]
        w = t*t*(3-2*t)
        a, b = keys[:len(w)], keys[length:]
        if keys.shape[1] == 4 and a[blend] @ b[blend] < 0:
            b = -b
        overlap = a*w + b*(1-w)
        if keys.shape[1] == 4:
            overlap = normalize(overlap)
        result = np.concatenate((overlap[blend:], keys[len(w):length], overlap[:blend+1]))
        return result[::2].round(7).tolist()

    rotations = {}
    for name, m in world.items():
        local = transposed(world[parents[name]]) @ m if parents[name] else m
        rotations[name] = cycle(quaternion(local))
    return {"hips": cycle(root), "rotations": rotations}


if __name__ == "__main__":
    clips = {"walk": retarget("FW", 494, 656, 10),
             "idle": retarget("ID", 700, 1060, 36)}
    (BUILD / "clips.json").write_text(json.dumps(clips))
