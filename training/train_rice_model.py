"""
Train the rice grain classifier and export assets/models/rice_model.tflite.

Fixes compared with the previous version:
  1. Reads straight from the raw frame folders (the old "clean_grain_dataset"
     lived in a temporary scratch folder that no longer exists).
  2. No more squashing 720x1280 portrait frames into 224x224. Squashing made
     every grain 1.8x thinner/fatter than it really is, while the app feeds the
     model an undistorted square crop -> grain shape (the main cue for
     slender vs round vs grits) never matched between training and the app.
  3. Training crops are square, at the SAME zoom levels the app uses
     (100% / 72% / 50% of the short side) plus everything in between, and they
     are always placed so they contain grains (a "single grain on paper" frame
     no longer produces empty-paper crops labelled as a variety).
  4. Resizing uses area averaging, matching Interpolation.average in the app
     (the app previously used point-sampled bilinear = aliasing/noisy texture).
  5. Honest validation: the last 50 frames of EACH video are held out with a
     10-frame gap, and validation is scored with the exact 3-scale ensemble
     the app runs, on the exported TFLite model.
  6. Stronger, realistic camera augmentation (exposure, white balance, blur,
     JPEG, noise) so the model depends less on one recording session.
"""

import os
import glob
import time
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
import tensorflow as tf

# ==============================================================================
# CONFIGURATION
# ==============================================================================
RAW_DATASET_DIR = os.environ.get("RICE_DATASET_DIR", r"D:\Rice Grain Varieties")
_REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL_OUT_PATH = os.path.join(_REPO, "app", "assets", "models", "rice_model.tflite")
LABELS_OUT_PATH = os.path.join(_REPO, "app", "assets", "models", "labels.txt")
CHECKPOINT_PATH = os.path.join(_REPO, "training", "best_rice_model.keras")

IMG_SIZE = 224
CACHE_SHORT_SIDE = 320          # frames cached at 320 x 569 (uint8)
AUG_SIZE = 320                  # augmented phone-photo crops cached at 320 x 320
AUG_SHARE = 0.35                # share of each batch taken from the augmented photos
BATCH_SIZE = 32
HEAD_EPOCHS = 5
FINETUNE_EPOCHS = 12
SEED = 42

# Same as the app (lib/services/tflite_classifier.dart)
APP_SCALES = [1.0, 0.72, 0.50]
APP_WEIGHTS = [0.20, 0.40, 0.40]

# Train-time zoom range (fraction of the short side), covers every app scale.
MIN_CROP_FRAC = 0.40
MAX_CROP_FRAC = 1.00

# Each class = 2 videos: frames 0..249 (video A) and 250..499 (video B).
# Hold out the last 50 frames of each video; skip 10 frames before them so
# near-identical neighbouring frames never sit on both sides of the split.
VAL_RANGES = [(200, 249), (450, 499)]
GAP_RANGES = [(190, 199), (440, 449)]

# `python train_rice_model.py --cross-video` = honest generalisation test:
# train ONLY on video A (frames 0..249) and test on video B (250..499), a
# different recording session. Writes to a separate file, not the app model.
import sys
CROSS_VIDEO = "--cross-video" in sys.argv
if CROSS_VIDEO:
    VAL_RANGES = [(250, 499)]
    GAP_RANGES = []
    MODEL_OUT_PATH = MODEL_OUT_PATH.replace(".tflite", "_crossvideo_test.tflite")
    LABELS_OUT_PATH = LABELS_OUT_PATH.replace(".txt", "_crossvideo_test.txt")
    CHECKPOINT_PATH = CHECKPOINT_PATH.replace(".keras", "_crossvideo_test.keras")

FOLDER_TO_LABEL_ID = [
    ("Bea Red", "bea_red"),
    ("Black rice", "black_rice"),
    ("Japonica", "japonica"),
    ("Pure pilit", "pure_pilit"),
    ("Red rice", "red_rice"),
    ("Rice corn white", "rice_corn_white"),
    ("Tapol pilit", "tapol_pilit"),
    ("Yellow corn", "yellow_corn"),
]
NUM_CLASSES = len(FOLDER_TO_LABEL_ID)


def _frame_number(path: str) -> int:
    name = os.path.splitext(os.path.basename(path))[0]
    try:
        return int(name.split("_")[-1])
    except ValueError:
        return -1


def _in(n, ranges):
    return any(a <= n <= b for a, b in ranges)


def _folder_root(variety: str) -> str:
    return os.path.join(RAW_DATASET_DIR, variety)


def _folder(variety: str) -> str:
    nested = os.path.join(RAW_DATASET_DIR, variety, variety)
    return nested if os.path.isdir(nested) else _folder_root(variety)


def grain_center(arr: np.ndarray):
    """
    Rough centre of the grains in a frame (all frames are grains on white
    paper). Returns (cx, cy) in pixels and the foreground fraction.
    """
    fg = grain_mask(arr)
    h, w = fg.shape
    frac = float(fg.mean())
    if frac < 0.002:
        return w / 2.0, h / 2.0, frac
    ys, xs = np.nonzero(fg)
    return float(xs.mean()), float(ys.mean()), frac


def grain_mask(arr: np.ndarray) -> np.ndarray:
    """
    Pixels that are grains rather than paper. Uses darkness/colour + edge
    strength vs. the paper, so it also finds white rice.
    """
    f = arr.astype(np.float32)
    gray = f.mean(axis=2)
    sat = f.max(axis=2) - f.min(axis=2)
    paper = np.percentile(gray, 90)
    gy = np.abs(np.diff(gray, axis=0, prepend=gray[:1]))
    gx = np.abs(np.diff(gray, axis=1, prepend=gray[:, :1]))
    edges = gx + gy
    fg = (gray < paper - 28) | (sat > 40) | (edges > 18)
    # Erode away tiny specks of dust: keep pixels whose 5x5 neighbourhood is mostly fg.
    fgf = fg.astype(np.float32)
    k = 5
    pad = np.pad(fgf, k // 2, mode="edge")
    cs = pad.cumsum(0).cumsum(1)
    cs = np.pad(cs, ((1, 0), (1, 0)))
    h, w = fg.shape
    box = cs[k:k + h, k:k + w] - cs[:h, k:k + w] - cs[k:k + h, :w] + cs[:h, :w]
    return box >= 0.6 * k * k


def load_augmented():
    """Images made by augment_new_photos.py (already square crops, 384x384)."""
    xs, ys = [], []
    for class_idx, (folder_name, _) in enumerate(FOLDER_TO_LABEL_ID):
        files = sorted(glob.glob(os.path.join(_folder_root(folder_name), "augmented", "*.jpg")))
        for fp in files:
            with Image.open(fp) as im:
                xs.append(np.asarray(im.convert("RGB").resize((AUG_SIZE, AUG_SIZE), Image.Resampling.BOX)))
                ys.append(class_idx)
        print(f"   {folder_name:16s} -> augmented {len(files):3d}")
    return xs, ys


def make_aug_crop(image, label):
    """Augmented images are already crops: only a light extra zoom (75-100%)."""
    frac = tf.random.uniform([], 0.75, 1.0)
    side = tf.cast(tf.floor(frac * AUG_SIZE), tf.int32)
    crop = tf.image.random_crop(image, [side, side, 3])
    crop = tf.image.resize(tf.cast(crop, tf.float32), [IMG_SIZE, IMG_SIZE], method="area")
    return crop / 255.0, label


def load_dataset():
    train, val = {"img": [], "c": [], "y": []}, {"img": [], "y": []}
    for class_idx, (folder_name, label_id) in enumerate(FOLDER_TO_LABEL_ID):
        files = sorted(glob.glob(os.path.join(_folder(folder_name), "*.jpg")))
        n_tr = n_va = 0
        for fp in files:
            n = _frame_number(fp)
            if _in(n, GAP_RANGES):
                continue
            with Image.open(fp) as im:
                im = im.convert("RGB")
                w, h = im.size
                s = CACHE_SHORT_SIDE / min(w, h)
                im = im.resize((round(w * s), round(h * s)), Image.Resampling.BOX)
                arr = np.asarray(im, dtype=np.uint8)
            if _in(n, VAL_RANGES):
                val["img"].append(arr)
                val["y"].append(class_idx)
                n_va += 1
            else:
                cx, cy, _ = grain_center(arr)
                train["img"].append(arr)
                train["c"].append((cx, cy))
                train["y"].append(class_idx)
                n_tr += 1
        print(f"   {folder_name:16s} -> train {n_tr:3d} | val {n_va:3d}")
    return train, val


# ------------------------------------------------------------------------------
# Augmentation (runs inside tf.data)
# ------------------------------------------------------------------------------
_GAUSS = tf.constant(
    np.outer([1, 4, 6, 4, 1], [1, 4, 6, 4, 1]).astype(np.float32) / 256.0
)[:, :, None, None] * tf.ones([1, 1, 3, 1])


def make_train_crop(image, center, label):
    """Square crop at a random zoom that always contains the grain centre."""
    shape = tf.shape(image)
    h = tf.cast(shape[0], tf.float32)
    w = tf.cast(shape[1], tf.float32)
    short = tf.minimum(h, w)
    side = tf.random.uniform([], MIN_CROP_FRAC, MAX_CROP_FRAC) * short
    side = tf.floor(side)
    cx, cy = center[0], center[1]
    # crop must contain the grain centre, with a margin so grains are not at the edge
    margin = side * 0.2
    x_lo = tf.maximum(0.0, cx - side + margin)
    x_hi = tf.maximum(x_lo, tf.minimum(w - side, cx - margin))
    y_lo = tf.maximum(0.0, cy - side + margin)
    y_hi = tf.maximum(y_lo, tf.minimum(h - side, cy - margin))
    x0 = tf.random.uniform([], x_lo, x_hi + 1e-3)
    y0 = tf.random.uniform([], y_lo, y_hi + 1e-3)
    x0 = tf.cast(tf.clip_by_value(x0, 0.0, w - side), tf.int32)
    y0 = tf.cast(tf.clip_by_value(y0, 0.0, h - side), tf.int32)
    side_i = tf.cast(side, tf.int32)
    crop = tf.image.crop_to_bounding_box(image, y0, x0, side_i, side_i)
    crop = tf.image.resize(tf.cast(crop, tf.float32), [IMG_SIZE, IMG_SIZE], method="area")
    return crop / 255.0, label


def camera_augment(image, label):
    image = tf.image.random_flip_left_right(image)
    image = tf.image.random_flip_up_down(image)
    image = tf.image.rot90(image, k=tf.random.uniform([], 0, 4, dtype=tf.int32))

    # exposure + white balance + contrast + saturation (phone camera variety)
    exposure = tf.random.uniform([], 0.65, 1.30)
    wb = tf.random.uniform([1, 1, 3], 0.90, 1.10)
    image = image * exposure * wb
    image = tf.image.random_contrast(image, 0.80, 1.20)
    image = tf.image.random_saturation(image, 0.80, 1.20)
    image = tf.clip_by_value(image, 0.0, 1.0)

    # slight defocus blur 30% of the time
    def blur(x):
        return tf.nn.depthwise_conv2d(x[None], _GAUSS, [1, 1, 1, 1], "SAME")[0]
    image = tf.cond(tf.random.uniform([]) < 0.3, lambda: blur(image), lambda: image)

    # sensor noise + JPEG compression
    image = image + tf.random.normal(tf.shape(image), 0.0, tf.random.uniform([], 0.0, 0.02))
    image = tf.clip_by_value(image, 0.0, 1.0)
    image = tf.image.random_jpeg_quality(image, 60, 98)
    image = tf.reshape(image, [IMG_SIZE, IMG_SIZE, 3])
    return image, label


def app_crop_np(arr: np.ndarray, frac: float) -> np.ndarray:
    """Exactly what the app does: centre square crop, area-resize to 224, /255."""
    im = Image.fromarray(arr)
    w, h = im.size
    side = max(1, round(min(w, h) * frac))
    x0, y0 = (w - side) // 2, (h - side) // 2
    im = im.crop((x0, y0, x0 + side, y0 + side)).resize((IMG_SIZE, IMG_SIZE), Image.Resampling.BOX)
    return np.asarray(im, dtype=np.float32) / 255.0


# ------------------------------------------------------------------------------
# Model
# ------------------------------------------------------------------------------
def build_model():
    """MobileNetV2 that takes 0..1 RGB (the app sends pixel/255)."""
    inputs = tf.keras.layers.Input(shape=(IMG_SIZE, IMG_SIZE, 3), name="input_rgb")
    x = tf.keras.layers.Rescaling(scale=2.0, offset=-1.0, name="mobilenet_scale")(inputs)
    base = tf.keras.applications.MobileNetV2(
        input_shape=(IMG_SIZE, IMG_SIZE, 3), include_top=False, weights="imagenet"
    )
    base.trainable = False
    x = base(x, training=False)
    x = tf.keras.layers.GlobalAveragePooling2D(name="gap")(x)
    x = tf.keras.layers.Dropout(0.35)(x)
    x = tf.keras.layers.Dense(128, activation="relu")(x)
    x = tf.keras.layers.Dropout(0.25)(x)
    outputs = tf.keras.layers.Dense(NUM_CLASSES, activation="softmax", name="probabilities")(x)
    return tf.keras.Model(inputs, outputs, name="rice_mobilenetv2"), base


def export_tflite(model, out_path):
    fixed_in = tf.keras.layers.Input(batch_shape=(1, IMG_SIZE, IMG_SIZE, 3), dtype=tf.float32)
    export_model = tf.keras.Model(fixed_in, model(fixed_in, training=False))
    converter = tf.lite.TFLiteConverter.from_keras_model(export_model)
    converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS]
    data = converter.convert()
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(data)
    return data


# ------------------------------------------------------------------------------
# Evaluation with the app's exact pipeline on the TFLite file
# ------------------------------------------------------------------------------
def evaluate_tflite(tflite_bytes, val):
    interp = tf.lite.Interpreter(model_content=tflite_bytes)
    interp.allocate_tensors()
    in_i = interp.get_input_details()[0]["index"]
    out_i = interp.get_output_details()[0]["index"]

    def predict(arr):
        combined = np.zeros(NUM_CLASSES, dtype=np.float32)
        for sc, wt in zip(APP_SCALES, APP_WEIGHTS):
            interp.set_tensor(in_i, app_crop_np(arr, sc)[None])
            interp.invoke()
            combined += interp.get_tensor(out_i)[0] * wt
        return combined

    def variants(arr):
        im = Image.fromarray(arr)
        yield "normal", arr
        yield "dim", np.asarray(ImageEnhance.Brightness(im).enhance(0.65))
        yield "bright", np.asarray(ImageEnhance.Brightness(im).enhance(1.25))
        yield "blurry", np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)))
        yield "warm_light", np.clip(arr * np.array([1.08, 1.0, 0.88]), 0, 255).astype(np.uint8)

    names = [n for n, _ in FOLDER_TO_LABEL_ID]
    results = {}
    confusion = np.zeros((NUM_CLASSES, NUM_CLASSES), dtype=int)
    low_conf = 0
    for arr, y in zip(val["img"], val["y"]):
        for vname, varr in variants(arr):
            p = predict(varr)
            pred = int(np.argmax(p))
            results.setdefault(vname, []).append(pred == y)
            if vname == "normal":
                confusion[y, pred] += 1
                if p[pred] < 0.60:
                    low_conf += 1

    print("\n=== HOLD-OUT ACCURACY (app's 3-scale pipeline, TFLite) ===")
    for vname, oks in results.items():
        print(f"   {vname:11s}: {np.mean(oks) * 100:5.1f}%  ({sum(oks)}/{len(oks)})")
    print(f"   'normal' photos below the app's 0.60 confidence threshold: {low_conf}/{len(val['y'])}")
    print("\nPer-variety (normal):")
    for i, n in enumerate(names):
        row = confusion[i]
        wrong = ", ".join(f"{names[j]}={row[j]}" for j in np.argsort(-row) if j != i and row[j] > 0)
        print(f"   {n:16s}: {row[i] / max(1, row.sum()) * 100:5.1f}%  {('confused with ' + wrong) if wrong else ''}")
    return float(np.mean(results["normal"]))


def main():
    t0 = time.time()
    tf.keras.utils.set_random_seed(SEED)

    print("1. Loading frames...")
    train, val = load_dataset()

    # Ragged images (all frames are the same size, but don't assume it)
    y_tr = tf.keras.utils.to_categorical(train["y"], NUM_CLASSES)
    centers = np.array(train["c"], dtype=np.float32)
    same_size = len({a.shape for a in train["img"]}) == 1
    assert same_size, "All frames must have the same resolution"
    x_tr = np.stack(train["img"])

    frames_ds = (
        tf.data.Dataset.from_tensor_slices((x_tr, centers, y_tr))
        .shuffle(len(x_tr), seed=SEED, reshuffle_each_iteration=True)
        .map(make_train_crop, num_parallel_calls=tf.data.AUTOTUNE)
    )
    steps = len(x_tr) // BATCH_SIZE
    aug_x, aug_y = ([], []) if CROSS_VIDEO else load_augmented()
    if aug_x:
        aug_ds = (
            tf.data.Dataset.from_tensor_slices(
                (np.stack(aug_x), tf.keras.utils.to_categorical(aug_y, NUM_CLASSES)))
            .shuffle(len(aug_x), seed=SEED, reshuffle_each_iteration=True)
            .map(make_aug_crop, num_parallel_calls=tf.data.AUTOTUNE)
            .repeat()
        )
        mixed = tf.data.Dataset.sample_from_datasets(
            [frames_ds.repeat(), aug_ds], weights=[1 - AUG_SHARE, AUG_SHARE], seed=SEED)
    else:
        mixed = frames_ds.repeat()
    train_ds = (
        mixed.map(camera_augment, num_parallel_calls=tf.data.AUTOTUNE)
        .batch(BATCH_SIZE)
        .prefetch(tf.data.AUTOTUNE)
    )

    # Keras-side validation: the app's three centre crops of each held-out frame
    xv, yv = [], []
    for arr, y in zip(val["img"], val["y"]):
        for sc in APP_SCALES:
            xv.append(app_crop_np(arr, sc))
            yv.append(y)
    val_ds = tf.data.Dataset.from_tensor_slices(
        (np.stack(xv), tf.keras.utils.to_categorical(yv, NUM_CLASSES))
    ).batch(BATCH_SIZE)

    model, base = build_model()
    loss_fn = tf.keras.losses.CategoricalCrossentropy(label_smoothing=0.1)

    print("\n2. Stage 1 - training the head...")
    model.compile(tf.keras.optimizers.Adam(1e-3), loss_fn, metrics=["accuracy"])
    model.fit(train_ds, validation_data=val_ds, epochs=HEAD_EPOCHS, steps_per_epoch=steps, verbose=2)

    print("\n3. Stage 2 - fine-tuning the top of MobileNetV2...")
    base.trainable = True
    for layer in base.layers[:-60]:
        layer.trainable = False
    for layer in base.layers:
        if isinstance(layer, tf.keras.layers.BatchNormalization):
            layer.trainable = False
    model.compile(tf.keras.optimizers.Adam(1e-4), loss_fn, metrics=["accuracy"])
    model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=FINETUNE_EPOCHS,
        steps_per_epoch=steps,
        verbose=2,
        callbacks=[
            tf.keras.callbacks.ReduceLROnPlateau("val_loss", factor=0.5, patience=2, min_lr=1e-6, verbose=1),
            tf.keras.callbacks.ModelCheckpoint(CHECKPOINT_PATH, monitor="val_loss", save_best_only=True, verbose=1),
            tf.keras.callbacks.EarlyStopping("val_loss", patience=5, restore_best_weights=True),
        ],
    )

    best = tf.keras.models.load_model(CHECKPOINT_PATH)

    print("\n4. Exporting TFLite...")
    tflite_bytes = export_tflite(best, MODEL_OUT_PATH)
    with open(LABELS_OUT_PATH, "w", encoding="utf-8") as f:
        for _, label_id in FOLDER_TO_LABEL_ID:
            f.write(f"{label_id}\n")
    print(f"   saved {MODEL_OUT_PATH} ({len(tflite_bytes) / 1024:.0f} KB)")

    evaluate_tflite(tflite_bytes, val)
    print(f"\nTotal time: {time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
