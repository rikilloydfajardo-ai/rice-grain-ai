# Rice Grain AI

**Rice grain variety classification and nutritional information system using image processing and a mobile camera.**
CSC 120 – Intelligent Systems final project · College of Engineering and Information Technology, Caraga State University – Cabadbaran Campus.

An offline Android app (Flutter) that identifies **8 local rice and corn-grit varieties** from a phone photo with an on-device **MobileNetV2** (TensorFlow Lite) model, then shows the variety's DOST-FNRI Philippine Food Composition Table (PhilFCT) values, cooking ratio and market price.

| Classes | Bea Red · Black rice · Japonica · Pure pilit · Red rice · Rice corn white · Tapol pilit · Yellow corn |
|---|---|
| Model | MobileNetV2 (ImageNet weights) + dense head, transfer learning + fine-tuning, 224×224 RGB input |
| Runtime | TensorFlow Lite on the phone CPU, 9.3 MB, no internet |
| Safeguard | Top-3 predictions; below 60 % confidence the app asks for a retake |

## Repository layout

```
rice-grain-ai/
├── app/                 Flutter project (lib/, android/, assets/models/rice_model.tflite, assets/data/nutrition.json)
├── training/            Dataset, training and evaluation scripts
│   ├── extract_bugas_frames.py      video → frames
│   ├── augment_new_photos.py        phone photos → augmented crops
│   ├── train_rice_model.py          MobileNetV2 training + TFLite export
│   ├── baseline_color_texture.py    colour/texture + logistic-regression baseline and all metrics
│   ├── models/                      comparison models used in the evaluation
│   └── requirements.txt
├── results/             metrics.json / metrics.csv, confusion matrix, learning curves, training logs
├── dataset/             how to get the full dataset + sample images per variety
└── docs/                presentation slides, project summary
```

The APK is attached to the **GitHub Release**, not stored in the repository.

## Results

Three test protocols (see `results/metrics.csv`):

| Test protocol | Baseline (colour + texture, LR) | MobileNetV2 |
|---|---|---|
| Same-video holdout — last 50 frames of every video, 800 images | 98.9 % (F1 0.99) | 100.0 % (F1 1.00) |
| Cross-video — train on video A, test on video B, 2,000 images | 25.4 % (F1 0.18) | 39.3 % (F1 0.27) |
| New phone session — 12 photos never used in training | 1 / 12 | 11 / 12 |

The final app model was additionally trained on augmented versions of the 12 photos (12 / 12 on them, which is no longer an unbiased test).

![Learning curves](results/learning_curve.png)
![Confusion matrix](results/confusion_matrix_cross_video.png)

**Interpretation.** Same-session scores are inflated for both models. On new photos the hand-crafted baseline collapses while the CNN generalises far better, but across recording sessions the CNN still confuses close-up white grains (→ Bea Red) and dark grains (→ Tapol pilit). The dataset has too few sessions; more sessions per variety is the main next step.

## Reproduce

### 1. App
```bash
cd app
flutter pub get
flutter build apk --release      # or: flutter run
flutter test
```

### 2. Training (Python 3.12)
```bash
cd training
python -m venv .venv && .venv\Scripts\activate        # Windows
pip install -r requirements.txt
set RICE_DATASET_DIR=D:\Rice Grain Varieties          # download: see dataset/README.md
python augment_new_photos.py                          # optional, if photos_* folders exist
python train_rice_model.py                            # writes app/assets/models/rice_model.tflite
python train_rice_model.py --cross-video              # generalisation test (separate model file)
python baseline_color_texture.py                      # baseline + all metrics → results/metrics.json
```
Training takes about 25 minutes on a laptop CPU (Intel i5-12450H).

## Limitations and responsible use
- Only 2 videos + 1–2 phone photos per variety, all on white paper, from one market.
- No "unknown / not rice" class; mixed or adulterated samples are not detected.
- Predictions are AI estimates, not laboratory analysis. Nutrition values are PhilFCT reference values per 100 g raw.
- Privacy: photos and scan history stay on the phone; the app has no account and needs no internet.

## Credits
- MobileNetV2 — Sandler et al., 2018; ImageNet pretrained weights via Keras.
- TensorFlow / TensorFlow Lite, Flutter, `tflite_flutter`, `image`.
- DOST-FNRI Philippine Food Composition Tables (PhilFCT) for nutrition data.
- Koklu et al., 2021, Rice Image Dataset — related work.
- An AI coding assistant (Claude) was used for code review, model debugging, evaluation scripts and slide drafting.

## Team
- Riki Lloyd T. Fajardo — rikilloyd.fajardo@csucc.edu.ph
- Bernadine Cabilogan
- Johnny Guzon

CLCZ4 · CSC 120 – Intelligent Systems · 1st Semester, A.Y. 2026–2027
