"""
Padaghan (augment) the new phone photos so the model learns this setup.

Reads every  D:\\Rice Grain Varieties\\<Variety>\\photos_*\\*.jpg
Writes        D:\\Rice Grain Varieties\\<Variety>\\augmented\\aug_<photo>_<n>.jpg

Each output is a different square crop of the original photo (zoomed in or
out, placed on the grains), rotated to any angle, flipped, and given a
different brightness / white balance / contrast / blur / noise / JPEG quality,
like a new phone photo. Every variety gets about TARGET_PER_CLASS images,
no matter how many originals it has.

Run:  D:\\dev\\ml-venv\\Scripts\\python augment_new_photos.py
"""

import glob
import io
import os
import random
import shutil

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

from train_rice_model import FOLDER_TO_LABEL_ID, RAW_DATASET_DIR, _folder_root, grain_mask

OUT_SIZE = 384
TARGET_PER_CLASS = 300
SEED = 7


def paper_color(arr: np.ndarray):
    gray = arr.mean(axis=2)
    paper = arr[gray >= np.percentile(gray, 80)]
    return tuple(int(v) for v in np.median(paper, axis=0))


def augment_once(im: Image.Image, mask_bbox, paper, rng: random.Random) -> Image.Image:
    w, h = im.size
    short = min(w, h)
    x0b, y0b, x1b, y1b = mask_bbox

    # 1) rotate the whole photo by any angle (fill the corners with paper colour)
    angle = rng.uniform(0, 360)
    rot = im.rotate(angle, resample=Image.Resampling.BILINEAR, fillcolor=paper)
    # rotate the grain bbox centre the same way
    cx, cy = (x0b + x1b) / 2 - w / 2, (y0b + y1b) / 2 - h / 2
    a = np.deg2rad(-angle)
    gcx = cx * np.cos(a) - cy * np.sin(a) + w / 2
    gcy = cx * np.sin(a) + cy * np.cos(a) + h / 2
    spread = max(x1b - x0b, y1b - y0b) / 2

    # 2) square crop on the grains, random zoom (same zoom range the app sees + closer)
    side = int(short * rng.uniform(0.22, 0.95))
    jitter = max(0.0, spread - side * 0.35)
    ccx = gcx + rng.uniform(-jitter, jitter)
    ccy = gcy + rng.uniform(-jitter, jitter)
    x0 = int(np.clip(ccx - side / 2, 0, w - side))
    y0 = int(np.clip(ccy - side / 2, 0, h - side))
    crop = rot.crop((x0, y0, x0 + side, y0 + side)).resize((OUT_SIZE, OUT_SIZE), Image.Resampling.BOX)

    # 3) flips
    if rng.random() < 0.5:
        crop = ImageOps.mirror(crop)

    # 4) lighting / camera variation
    crop = ImageEnhance.Brightness(crop).enhance(rng.uniform(0.65, 1.30))
    crop = ImageEnhance.Contrast(crop).enhance(rng.uniform(0.80, 1.20))
    crop = ImageEnhance.Color(crop).enhance(rng.uniform(0.80, 1.20))
    arr = np.asarray(crop, dtype=np.float32)
    arr *= np.array([rng.uniform(0.90, 1.10) for _ in range(3)], dtype=np.float32)
    # soft shadow / uneven light across the frame
    if rng.random() < 0.4:
        g = np.linspace(rng.uniform(0.75, 1.0), rng.uniform(1.0, 1.1), OUT_SIZE, dtype=np.float32)
        grad = g[None, :, None] if rng.random() < 0.5 else g[:, None, None]
        arr *= grad
    if rng.random() < 0.5:
        arr += np.random.default_rng(rng.randrange(1 << 30)).normal(0, rng.uniform(1, 6), arr.shape)
    crop = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    if rng.random() < 0.3:
        crop = crop.filter(ImageFilter.GaussianBlur(rng.uniform(0.4, 1.4)))

    # 5) JPEG re-compression like a messaging app
    buf = io.BytesIO()
    crop.save(buf, "JPEG", quality=rng.randint(60, 95))
    buf.seek(0)
    return Image.open(buf).convert("RGB")


def main():
    rng = random.Random(SEED)
    total = 0
    for folder_name, label_id in FOLDER_TO_LABEL_ID:
        root = _folder_root(folder_name)
        photos = sorted(glob.glob(os.path.join(root, "photos_*", "*.jpg")))
        out_dir = os.path.join(root, "augmented")
        if os.path.isdir(out_dir):
            shutil.rmtree(out_dir)
        if not photos:
            print(f"   {folder_name:16s}: no new photos, skipped")
            continue
        os.makedirs(out_dir)
        per_photo = int(np.ceil(TARGET_PER_CLASS / len(photos)))
        for fp in photos:
            im = ImageOps.exif_transpose(Image.open(fp)).convert("RGB")
            # work at ~1500 px short side: still sharper than the 384 px output
            # at the closest zoom, and ~7x faster to rotate than 12 MP
            s = 1500 / min(im.size)
            if s < 1:
                im = im.resize((round(im.width * s), round(im.height * s)), Image.Resampling.BOX)
            # grain bbox found on a small copy, scaled back up
            small = im.copy()
            small.thumbnail((640, 640))
            sarr = np.asarray(small)
            m = grain_mask(sarr)
            ys, xs = np.nonzero(m)
            k = im.width / small.width
            if len(xs):
                bbox = (np.percentile(xs, 2) * k, np.percentile(ys, 2) * k,
                        np.percentile(xs, 98) * k, np.percentile(ys, 98) * k)
            else:
                bbox = (0, 0, im.width, im.height)
            paper = paper_color(sarr)
            stem = os.path.splitext(os.path.basename(fp))[0]
            for n in range(per_photo):
                augment_once(im, bbox, paper, rng).save(
                    os.path.join(out_dir, f"aug_{stem}_{n:03d}.jpg"), quality=92)
        made = len(os.listdir(out_dir))
        total += made
        print(f"   {folder_name:16s}: {len(photos)} photo(s) -> {made} augmented")
    print(f"Done: {total} augmented images.")


if __name__ == "__main__":
    main()
