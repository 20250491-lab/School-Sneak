"""
Slices the original sprite sheets in assets/ into individual animation frames
in assets/sprites/<character>/<animation>_<n>.png (already generated for you).

Only needed if you ever edit the original sheets. Requires: pip install pillow numpy scipy
Run from the project root:  python tools/slice_sprites.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
OUT = os.path.join(ASSETS, "sprites")


def row(r, n):
    return [(r, c) for c in range(n)]


CHARS = {
    "player": dict(
        file="main character.png",
        scale=0.27,
        anims={
            "idle": row(0, 4),
            "walk": row(4, 6),
            "sneak": [(1, 1), (3, 1), (1, 3), (3, 1)],
            "caught": [(1, 2), (3, 3)],
            "win": [(2, 1)],
        },
    ),
    "villain": dict(
        file="villain.png",
        scale=0.46,
        anims={
            "idle": row(0, 4),
            "walk_down": row(1, 4),
            "walk_up": row(2, 4),
            "walk_left": row(3, 4),
            "walk_right": row(4, 4),
            "run": row(5, 4),
            "scold": row(6, 4),
            "grab": row(7, 4),
        },
    ),
    "npc1": dict(file="npc1.png", scale=0.23, anims={"idle": row(0, 4)}),
    "npc2": dict(file="npc2.png", scale=0.23, anims={"idle": row(0, 4)}),
}


def find_frames(img):
    """Return a grid [row][col] of RGBA frames (cropped, transparent background)."""
    arr = np.array(img.convert("RGBA"))
    alpha = arr[:, :, 3] > 20
    grown = ndimage.binary_dilation(alpha, iterations=6)
    labels, _ = ndimage.label(grown)
    frames = []
    for i, s in enumerate(ndimage.find_objects(labels)):
        mask = (labels[s] == i + 1)
        if (mask & alpha[s]).sum() < 300:
            continue
        crop = arr[s].copy()
        crop[:, :, 3] = np.where(mask, crop[:, :, 3], 0)
        ys, xs = np.where(crop[:, :, 3] > 20)
        crop = crop[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        cy = (s[0].start + s[0].stop) / 2
        cx = (s[1].start + s[1].stop) / 2
        frames.append((cy, cx, Image.fromarray(crop)))
    # group into rows by vertical centre
    frames.sort(key=lambda f: f[0])
    heights = sorted(f[2].height for f in frames)
    gap = heights[len(heights) // 2] * 0.5
    rows, cur = [], [frames[0]]
    for f in frames[1:]:
        if abs(f[0] - np.mean([g[0] for g in cur])) > gap:
            rows.append(cur)
            cur = [f]
        else:
            cur.append(f)
    rows.append(cur)
    return [[f[2] for f in sorted(r, key=lambda f: f[1])] for r in rows]


def main():
    for name, spec in CHARS.items():
        grid = find_frames(Image.open(os.path.join(ASSETS, spec["file"])))
        s = spec["scale"]
        used = []
        for anim, cells in spec["anims"].items():
            for i, (r, c) in enumerate(cells):
                im = grid[r][c]
                im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
                used.append((anim, i, im))
        cw = max(u[2].width for u in used)
        ch = max(u[2].height for u in used)
        if cw % 2:
            cw += 1
        folder = os.path.join(OUT, name)
        os.makedirs(folder, exist_ok=True)
        for anim, i, im in used:
            canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            canvas.paste(im, ((cw - im.width) // 2, ch - im.height), im)  # feet at bottom-centre
            canvas.save(os.path.join(folder, f"{anim}_{i}.png"))
        print(name, "canvas", cw, "x", ch, "frames", len(used))


if __name__ == "__main__":
    main()
