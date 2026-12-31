"""Reads a Skyrim SE body mesh (.nif): vertices, UVs, triangles and bone weights."""
import struct

class R:
    def __init__(s, b, o=0): s.b, s.o = b, o
    def get(s, f):
        v = struct.unpack_from("<" + f, s.b, s.o); s.o += struct.calcsize("<" + f)
        return v if len(v) > 1 else v[0]

def transform(r):
    m = r.get("9f"); t = r.get("3f"); sc = r.get("f")
    return (m, t, sc)

def load(path):
    b = open(path, "rb").read()
    r = R(b, b.index(b"\n") + 1)
    version, _, user, n = r.get("IBII")
    stream = r.get("I")
    if version != 0x14020007 or stream != 100:
        raise ValueError("Not a Skyrim SE mesh (build it for SSE in BodySlide)")
    for _ in range(3):
        ln = r.get("B"); r.o += ln
    types = []
    for _ in range(r.get("H")):
        ln = r.get("I"); types.append(b[r.o:r.o+ln].decode()); r.o += ln
    index = [r.get("H") & 0x7FFF for _ in range(n)]
    sizes = [r.get("I") for _ in range(n)]
    count, _ = r.get("II")
    strings = []
    for _ in range(count):
        ln = r.get("I"); strings.append(b[r.o:r.o+ln].decode("latin1")); r.o += ln
    groups = r.get("I"); r.o += 4 * groups
    blocks = []
    for i in range(n):
        blocks.append((types[index[i]], r.o)); r.o += sizes[i]

    def name_of(i):
        return strings[R(b, blocks[i][1]).get("i")]

    shapes = []
    for i, (kind, off) in enumerate(blocks):
        if kind != "BSTriShape":
            continue
        s = R(b, off); s.get("i"); extra = s.get("I"); s.o += 4 * extra; s.get("i")
        s.get("I"); transform(s); s.get("i"); s.get("4f")
        skin = s.get("i")
        if skin < 0:
            continue
        k = R(b, blocks[skin][1])
        data_ref, part_ref, _, nbones = k.get("iiiI")
        bones = [name_of(k.get("i")) for _ in range(nbones)]

        d = R(b, blocks[data_ref][1]); transform(d); d.get("I"); weighted = d.get("B")
        bind = []
        for _ in range(nbones):
            bind.append(transform(d)); d.get("4f"); nv = d.get("H")
            if weighted: d.o += 6 * nv

        p = R(b, blocks[part_ref][1])
        nparts, size, vsize, desc = p.get("IIIQ")
        raw = p.o; p.o += size
        uvo, nro, sko = ((desc >> 8) & 15) * 4, ((desc >> 16) & 15) * 4, ((desc >> 28) & 15) * 4
        verts, uvs, normals, weights, tris = [], [], [], [], []
        for v in range(size // vsize):
            base = raw + v * vsize
            verts.append(struct.unpack_from("<3f", b, base))
            uvs.append(struct.unpack_from("<2e", b, base + uvo))
            normals.append(tuple(c / 127.5 - 1 for c in b[base+nro:base+nro+3]))
            weights.append((struct.unpack_from("<4e", b, base + sko), b[base+sko+8:base+sko+12]))
        local = {}
        for _ in range(nparts):
            nv, nt, nb, ns, nw = p.get("5H")
            pbones = [p.get("H") for _ in range(nb)]
            vmap = [p.get("H") for _ in range(nv)] if p.get("B") else list(range(nv))
            if p.get("B"): p.o += 4 * nv * nw
            p.o += 2 * ns
            if p.get("B"): p.o += 6 * nt
            if p.get("B"): p.o += nv * nw
            p.get("H"); p.get("Q")
            tris += [p.get("3H") for _ in range(nt)]
            for v in vmap:
                local[v] = pbones
        named = []
        for v, (w, ids) in enumerate(weights):
            pb = local.get(v)
            named.append([(pb[j] if pb and j < len(pb) else j, x) for x, j in zip(w, ids) if x > 0])
        shapes.append(dict(bones=bones, bind=bind, verts=verts, uvs=uvs, normals=normals,
                           weights=named, tris=tris, npart=nparts))
    if not shapes:
        raise ValueError("No skinned body shape found")
    return max(shapes, key=lambda s: len(s["verts"]))
