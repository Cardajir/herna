"""Puts the arms of the "_carry" clips in front of the body, hands on the sides of the crate.
python3 assets/tools/carry_front.py assets/models/people/*.glb     (run after people.py; safe to run again)
Works on the glb itself: only the arm rotations of the idle_carry, walk_carry and run_carry clips change."""
import json, struct, sys
import numpy as np

# where a hand goes, in metres in front of a standing person: sideways, up, forward (game size is 0.92 of this)
HAND = (.30, 1.02, .34)

def qmul(a, b):
    x, y, z, w = a; X, Y, Z, W = b
    return np.array([w*X + x*W + y*Z - z*Y, w*Y - x*Z + y*W + z*X, w*Z + x*Y - y*X + z*W, w*W - x*X - y*Y - z*Z])
def inv(q): return np.array([-q[0], -q[1], -q[2], q[3]])
def rot(q, v): return qmul(qmul(q, np.array([*v, 0.])), inv(q))[:3]
def unit(v): return v / np.linalg.norm(v)
def arc(a, b):
    a, b = unit(a), unit(b)
    return unit(np.array([*np.cross(a, b), 1 + a @ b]))

def patch(path):
    d = open(path, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]
    j = json.loads(d[20:20 + n]); blob = bytearray(d[28 + n:])
    nodes = j['nodes']; name = {x['name']: i for i, x in enumerate(nodes) if 'name' in x}
    up = {c: i for i, x in enumerate(nodes) for c in x.get('children', [])}

    def read(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]
        assert a['componentType'] == 5126 and 'byteStride' not in v
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.frombuffer(bytes(blob[o:o + 4 * c * a['count']]), '<f4').reshape(a['count'], c).astype(float)
    def write(arr, kind):
        while len(blob) % 4: blob.append(0)
        b = np.asarray(arr, '<f4'); j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': b.nbytes}); blob.extend(b.tobytes())
        a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': 5126, 'count': len(b), 'type': kind}
        if kind == 'SCALAR': a['min'] = [float(b.min())]; a['max'] = [float(b.max())]
        j['accessors'].append(a); return len(j['accessors']) - 1
    def tracks(an):
        return {(c['target']['node'], c['target']['path']): (read(an['samplers'][c['sampler']]['input'])[:, 0], read(an['samplers'][c['sampler']]['output'])) for c in an['channels']}
    def local(tr, i, t):
        x = nodes[i]; out = []
        for p, k in (('rotation', [0, 0, 0, 1]), ('translation', [0, 0, 0])):
            if (i, p) in tr:
                T, V = tr[i, p]; k1 = int(np.clip(np.searchsorted(T, t), 1, len(T) - 1)) if len(T) > 1 else 0; k0 = max(0, k1 - 1)
                f = 0 if k0 == k1 else float(np.clip((t - T[k0]) / (T[k1] - T[k0]), 0, 1)); a, b = V[k0], V[k1]
                if p == 'rotation' and a @ b < 0: b = -b
                v = a + (b - a) * f; out.append(unit(v) if p == 'rotation' else v)
            else: out.append(np.array(x.get(p, k), float))
        return out
    def world(tr, i, t):
        q, p = local(tr, i, t)
        if i in up:
            Q, P = world(tr, up[i], t); return qmul(Q, q), P + rot(Q, p)
        return q, p

    clips = {a['name']: a for a in j['animations']}; idle = tracks(clips['idle'])
    for cn in ('idle_carry', 'walk_carry', 'run_carry'):
        an = clips[cn]; tr = tracks(an); times = max((T for T, _ in tr.values()), key=len); out = {}
        for sd in 'LR':
            cl, ua, fa, ha = (name[f'Bip01 {sd} {b}'] for b in ('Clavicle', 'UpperArm', 'Forearm', 'Hand'))
            tu, tf, th = (local(tr, b, 0)[1] for b in (ua, fa, ha)); a, b = np.linalg.norm(tf), np.linalg.norm(th)
            lu, lf, lh = (local(idle, k, 0)[0] for k in (ua, fa, ha)); sx = np.sign(world(idle, ua, 0)[1][0])
            for t in times:
                Q, P = world(tr, cl, t); s = P + rot(Q, tu); g = np.array([sx * HAND[0], HAND[1], HAND[2]])
                v = g - s; r = min(np.linalg.norm(v), (a + b) * .985); v = unit(v)
                # elbow: hangs down and a little outwards
                pole = np.array([sx * .45, -1., -.25]); pole = unit(pole - v * (pole @ v)); c = (a*a + r*r - b*b) / (2*a*r)
                e = s + v * a * c + pole * a * np.sqrt(max(0, 1 - c*c)); h = s + v * r
                qu = qmul(Q, lu); qu = qmul(arc(rot(qu, tf), e - s), qu); qf = qmul(qu, lf); qf = qmul(arc(rot(qf, th), h - e), qf)
                for k, q in ((ua, qmul(inv(Q), qu)), (fa, qmul(inv(qu), qf)), (ha, lh)):
                    l = out.setdefault(k, []); l.append(-q if l and l[-1] @ q < 0 else q)
        ti = write(times, 'SCALAR')
        for c in an['channels']:
            k = c['target']['node']
            if k in out and c['target']['path'] == 'rotation':
                an['samplers'].append({'input': ti, 'output': write(out[k], 'VEC4'), 'interpolation': 'LINEAR'}); c['sampler'] = len(an['samplers']) - 1
    while len(blob) % 4: blob.append(0)
    j['buffers'][0]['byteLength'] = len(blob); js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(blob)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(blob), b'BIN\0') + blob)
    print(path, len(d) // 1024, '->', (28 + len(js) + len(blob)) // 1024, 'KB')

for p in sys.argv[1:]: patch(p)
