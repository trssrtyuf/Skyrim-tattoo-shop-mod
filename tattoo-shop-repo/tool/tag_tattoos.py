"""Work out where each SlaveTats body tattoo sits in 3D, so the shop camera can look at it.
Usage:  python tag_tattoos.py femalebody_1.nif "...\\textures\\actors\\character\\slavetats" [more folders]
Writes locations.json next to this script."""
import json, math, sys
from pathlib import Path
from PIL import Image
import nifbody

N = 512  # texture sampling size

def sub(a, b): return (a[0]-b[0], a[1]-b[1], a[2]-b[2])
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def unit(a):
    l = math.sqrt(sum(c*c for c in a)) or 1.0
    return tuple(c/l for c in a)
def rotate(m, v): return tuple(m[r*3]*v[0] + m[r*3+1]*v[1] + m[r*3+2]*v[2] for r in range(3))

def surface(mesh):
    """For every used texel: (index, position, normal, triangle, 3D area it covers)."""
    V, U, T = mesh["verts"], mesh["uvs"], mesh["tris"]
    # smooth normals from the geometry (the body mesh stores none), merged across texture seams
    acc = {}
    key = [tuple(round(c, 3) for c in v) for v in V]
    for a, b, c in T:
        n = cross(sub(V[b], V[a]), sub(V[c], V[a]))
        for i in (a, b, c):
            acc[key[i]] = tuple(x+y for x, y in zip(acc.get(key[i], (0, 0, 0)), n))
    normals = [unit(acc.get(k, (0, 0, 1))) for k in key]
    out = []
    for t, (a, b, c) in enumerate(T):
        (ax, ay), (bx, by), (cx, cy) = [(U[i][0]*N, U[i][1]*N) for i in (a, b, c)]
        det = (by-cy)*(ax-cx) + (cx-bx)*(ay-cy)
        if abs(det) < 1e-9:
            continue
        inside = []
        for y in range(max(0, int(min(ay, by, cy))), min(N, int(max(ay, by, cy)) + 1)):
            for x in range(max(0, int(min(ax, bx, cx))), min(N, int(max(ax, bx, cx)) + 1)):
                u = ((by-cy)*(x+.5-cx) + (cx-bx)*(y+.5-cy)) / det
                v = ((cy-ay)*(x+.5-cx) + (ax-cx)*(y+.5-cy)) / det
                w = 1-u-v
                if u >= 0 and v >= 0 and w >= 0:
                    inside.append((y*N+x, u, v, w))
        if not inside:
            continue
        area = math.sqrt(sum(q*q for q in cross(sub(V[b], V[a]), sub(V[c], V[a])))) / 2 / len(inside)
        for i, u, v, w in inside:
            pos = tuple(u*V[a][k] + v*V[b][k] + w*V[c][k] for k in range(3))
            nrm = tuple(u*normals[a][k] + v*normals[b][k] + w*normals[c][k] for k in range(3))
            out.append((i, pos, nrm, t, area))
    return out

def locate(alpha, mesh, texels):
    hit = [s for s in texels if alpha[s[0]] > 40]
    total = sum(s[4] for s in hit)
    if not total:
        return None
    centre = tuple(sum(s[1][k]*s[4] for s in hit) / total for k in range(3))
    # which horizontal direction sees the most of the design (0 = front, 90 = right side)
    bins = {}
    for s in hit:
        key = (round(s[2][0], 1), round(s[2][1], 1))
        bins[key] = bins.get(key, 0) + s[4]
    def seen(deg):
        dx, dy = math.sin(math.radians(deg)), math.cos(math.radians(deg))
        return sum(w * max(0.0, nx*dx + ny*dy) for (nx, ny), w in bins.items())
    angle = math.radians(max(range(0, 360, 5), key=seen))
    up = sum(s[2][2]*s[4] for s in hit) / total
    up = max(-0.4, min(0.4, up))
    facing = (math.sin(angle)*math.sqrt(1-up*up), math.cos(angle)*math.sqrt(1-up*up), up)
    # size of the design: distance from its centre that holds 92% of it
    spread, running = 0.0, 0.0
    for d, w in sorted((math.dist(s[1], centre), s[4]) for s in hit):
        running += w; spread = d
        if running >= 0.92*total:
            break
    dist = max(35.0, min(190.0, spread / 0.27))
    # the bone that moves this patch of skin the most (skipping jiggle and twist bones)
    score = {}
    for s in hit:
        for v in mesh["tris"][s[3]]:
            for bone, w in mesh["weights"][v]:
                name = mesh["bones"][bone]
                if name.startswith("NPC ") and "[" in name and "Twist" not in name:
                    score[bone] = score.get(bone, 0) + w*s[4]
    bone = max(score, key=score.get)
    m, t, sc = mesh["bind"][bone]
    local = [c*sc + t[k] for k, c in enumerate(rotate(m, centre))]
    normal = rotate(m, facing)
    return {"bone": mesh["bones"][bone], "at": [round(x, 4) for x in (*local, *normal, dist)]}, \
           (centre, facing, dist)

def alpha_of(path):
    return Image.open(path).convert("RGBA").split()[3].resize((N, N)).tobytes()

def main(nif, folders):
    mesh = nifbody.load(nif)
    texels = surface(mesh)
    result, missing = {}, 0
    for folder in map(Path, folders):
        for listing in folder.rglob("*.json"):
            try:
                for e in json.loads(listing.read_text(encoding="utf-8-sig")):
                    e = {k.lower(): v for k, v in e.items()}
                    if str(e.get("area", "")).lower() != "body":
                        continue
                    tex = folder / e["texture"].replace("\\", "/")
                    if not tex.is_file():
                        missing += 1
                        continue
                    found = locate(alpha_of(tex), mesh, texels)
                    if found:
                        result[e["texture"]] = found[0]
                        print(f'{found[0]["bone"]:24} {e["texture"]}')
            except Exception as err:
                print(f"Skipped {listing.name}: {err}")
    (Path(__file__).parent / "locations.json").write_text(json.dumps(result, indent=1))
    print(f"\n{len(result)} tattoos located, {missing} textures not found. Saved locations.json")

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:]) if len(sys.argv) > 2 else print(__doc__)
