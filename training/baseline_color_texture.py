"""
Classical baseline vs. the CNN, for the Results slide.

Baseline = hand-crafted features (RGB colour histogram + gradient-magnitude
texture histogram) + logistic regression, scored with the same 3-scale centre
crops the app uses. Protocols:
  A) same-video holdout  : train on frames, test on the last 50 frames of each video
  B) cross-video         : train on video A (frames 0-249), test on video B (250-499)
  C) new phone session   : train on frames, test on the 12 phone photos (2026-11-30)
For the CNN on protocol C the model that never saw those photos is used
(training/models/rice_model_v2_frames_only.tflite).

Run (from training/):  python baseline_color_texture.py
"""

import glob
import json
import os

import numpy as np
import tensorflow as tf
from PIL import Image, ImageOps
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, confusion_matrix, f1_score, precision_recall_fscore_support
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

import train_rice_model as T

NAMES = [n for n, _ in T.FOLDER_TO_LABEL_ID]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "results", "metrics.json")
# Model files compared below (place them in training/models/):
#   rice_model_v2_frames_only.tflite, rice_model_crossvideo_test.tflite,
#   rice_model_original.tflite; the final model is app/assets/models/rice_model.tflite
MD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "models")
FINAL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "app", "assets", "models", "rice_model.tflite")


def features(img01: np.ndarray) -> np.ndarray:
    q = np.clip((img01 * 8).astype(int), 0, 7)
    idx = q[..., 0] * 64 + q[..., 1] * 8 + q[..., 2]
    color = np.bincount(idx.ravel(), minlength=512).astype(np.float32)
    color /= color.sum()
    g = img01.mean(axis=2)
    mag = np.hypot(np.diff(g, axis=0)[:, :-1], np.diff(g, axis=1)[:-1, :])
    tex, _ = np.histogram(mag, bins=16, range=(0, 0.5))
    tex = tex.astype(np.float32) / tex.sum()
    return np.concatenate([color, tex])


def load_frames(ranges_fn):
    xs, ys = [], []
    for ci, (folder, _) in enumerate(T.FOLDER_TO_LABEL_ID):
        for fp in sorted(glob.glob(os.path.join(T._folder(folder), "*.jpg"))):
            n = T._frame_number(fp)
            if not ranges_fn(n):
                continue
            with Image.open(fp) as im:
                im = im.convert("RGB")
                w, h = im.size
                s = T.CACHE_SHORT_SIDE / min(w, h)
                xs.append(np.asarray(im.resize((round(w * s), round(h * s)), Image.Resampling.BOX)))
                ys.append(ci)
    return xs, np.array(ys)


def load_photos():
    xs, ys = [], []
    for ci, (folder, _) in enumerate(T.FOLDER_TO_LABEL_ID):
        for fp in sorted(glob.glob(os.path.join(T._folder_root(folder), "photos_*", "*.jpg"))):
            im = ImageOps.exif_transpose(Image.open(fp)).convert("RGB")
            im.thumbnail((1200, 1200))
            xs.append(np.asarray(im))
            ys.append(ci)
    return xs, np.array(ys)


def feats_3scale(arrs):
    return [np.stack([features(T.app_crop_np(a, sc)) for sc in T.APP_SCALES]) for a in arrs]


def fit_baseline(train_arrs, y):
    F = feats_3scale(train_arrs)
    X = np.concatenate(F)
    Y = np.repeat(y, len(T.APP_SCALES))
    clf = make_pipeline(StandardScaler(), LogisticRegression(max_iter=3000, C=0.5))
    clf.fit(X, Y)
    return clf


def predict_baseline(clf, arrs):
    preds = []
    for f in feats_3scale(arrs):
        p = clf.predict_proba(f)
        preds.append(int(np.argmax((p * np.array(T.APP_WEIGHTS)[:, None]).sum(0))))
    return np.array(preds)


def predict_cnn(path, arrs):
    it = tf.lite.Interpreter(model_path=path)
    it.allocate_tensors()
    i = it.get_input_details()[0]["index"]
    o = it.get_output_details()[0]["index"]
    out = []
    for a in arrs:
        p = np.zeros(len(NAMES))
        for sc, wt in zip(T.APP_SCALES, T.APP_WEIGHTS):
            it.set_tensor(i, T.app_crop_np(a, sc)[None])
            it.invoke()
            p += it.get_tensor(o)[0] * wt
        out.append(int(p.argmax()))
    return np.array(out)


def summary(y, p):
    pr, rc, f1, _ = precision_recall_fscore_support(y, p, labels=range(len(NAMES)), zero_division=0)
    return {
        "accuracy": float(accuracy_score(y, p)),
        "macro_f1": float(f1_score(y, p, average="macro", labels=range(len(NAMES)), zero_division=0)),
        "correct": int((y == p).sum()),
        "n": int(len(y)),
        "per_class": {NAMES[k]: {"precision": float(pr[k]), "recall": float(rc[k]), "f1": float(f1[k])}
                      for k in range(len(NAMES))},
        "confusion": confusion_matrix(y, p, labels=range(len(NAMES))).tolist(),
    }


def main():
    res = {}
    in_val = lambda n: T._in(n, [(200, 249), (450, 499)])
    in_gap = lambda n: T._in(n, [(190, 199), (440, 449)])

    print("A) same-video holdout")
    xtr, ytr = load_frames(lambda n: n >= 0 and not in_val(n) and not in_gap(n))
    xva, yva = load_frames(in_val)
    clf_a = fit_baseline(xtr, ytr)
    res["A_baseline"] = summary(yva, predict_baseline(clf_a, xva))
    res["A_cnn_v2"] = summary(yva, predict_cnn(os.path.join(MD, "rice_model_v2_frames_only.tflite"), xva))
    print("   baseline", res["A_baseline"]["accuracy"], "cnn", res["A_cnn_v2"]["accuracy"])

    print("B) cross-video")
    xa, ya = load_frames(lambda n: 0 <= n <= 249)
    xb, yb = load_frames(lambda n: 250 <= n <= 499)
    clf_b = fit_baseline(xa, ya)
    res["B_baseline"] = summary(yb, predict_baseline(clf_b, xb))
    res["B_cnn_crossvideo"] = summary(yb, predict_cnn(os.path.join(MD, "rice_model_crossvideo_test.tflite"), xb))
    print("   baseline", res["B_baseline"]["accuracy"], "cnn", res["B_cnn_crossvideo"]["accuracy"])

    print("C) new phone photos")
    xp, yp = load_photos()
    res["C_baseline"] = summary(yp, predict_baseline(clf_a, xp))
    res["C_cnn_original"] = summary(yp, predict_cnn(os.path.join(MD, "rice_model_original.tflite"), xp))
    res["C_cnn_v2"] = summary(yp, predict_cnn(os.path.join(MD, "rice_model_v2_frames_only.tflite"), xp))
    res["C_cnn_v3_in_sample"] = summary(yp, predict_cnn(FINAL, xp))
    for k in ["C_baseline", "C_cnn_original", "C_cnn_v2", "C_cnn_v3_in_sample"]:
        print("  ", k, res[k]["correct"], "/", res[k]["n"])

    with open(OUT, "w") as f:
        json.dump(res, f, indent=1)
    print("saved", OUT)


if __name__ == "__main__":
    main()
