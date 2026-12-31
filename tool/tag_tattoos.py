"""Work out where each SlaveTats body tattoo sits, using areas.png.
Usage:  python tag_tattoos.py "...\\textures\\actors\\character\\slavetats" [more folders]
Writes locations.json next to this script."""
import json, sys
from pathlib import Path
from PIL import Image, ImageChops

HERE = Path(__file__).parent
COLOURS = {"ass": "ff1500", "back": "00e1ff", "neck": "7f6a00", "tits": "00ff37", "belly": "1000ff",
           "womb": "ff00e5", "thighs": "ffdd00", "calves": "ff5400", "arms": "8300ff"}
SIDED = {"arms", "thighs", "calves"}
N = 1024

def masks():
    m = Image.open(HERE / "areas.png").convert("RGBA").resize((N, N), Image.NEAREST)
    bands = m.split()
    out = {}
    for name, hx in COLOURS.items():
        mask = bands[3].point(lambda a: 255 if a > 200 else 0)
        for i in range(3):
            v = int(hx[i*2:i*2+2], 16)
            mask = ImageChops.darker(mask, bands[i].point(lambda p, v=v: 255 if abs(p - v) <= 24 else 0))
        out[name] = mask
    return out

def count(img):
    return img.histogram()[255]

def classify(path, area_masks):
    alpha = Image.open(path).convert("RGBA").resize((N, N)).split()[3].point(lambda a: 255 if a > 40 else 0)
    hits = {k: ImageChops.darker(alpha, m) for k, m in area_masks.items()}
    total = sum(count(h) for h in hits.values())
    if not total:
        return "full"
    best = max(hits, key=lambda k: count(hits[k]))
    if count(hits[best]) / total < 0.6:
        return "full"
    if best not in SIDED:
        return best
    left = count(hits[best].crop((0, 0, N // 2, N))) / count(hits[best])
    if left >= 0.8: return best + "_left"
    if left <= 0.2: return best + "_right"
    return "full"

def main(folders):
    area_masks, result, missing = masks(), {}, 0
    for folder in map(Path, folders):
        for listing in folder.rglob("*.json"):
            try:
                entries = json.loads(listing.read_text(encoding="utf-8-sig"))
                for e in entries:
                    e = {k.lower(): v for k, v in e.items()}
                    if str(e.get("area", "")).lower() != "body":
                        continue
                    tex = folder / e["texture"].replace("\\", "/")
                    if not tex.is_file():
                        missing += 1
                        continue
                    result[e["texture"]] = classify(tex, area_masks)
                    print(f'{result[e["texture"]]:13} {e["texture"]}')
            except Exception as err:
                print(f"Skipped {listing.name}: {err}")
    (HERE / "locations.json").write_text(json.dumps(result, indent=1))
    print(f"\n{len(result)} tattoos tagged, {missing} textures not found. Saved locations.json")

if __name__ == "__main__":
    main(sys.argv[1:]) if len(sys.argv) > 1 else print(__doc__)
