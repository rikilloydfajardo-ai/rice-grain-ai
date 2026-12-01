# Dataset

The full dataset (≈ 740 MB) is not stored in Git.

**Download:** [Rice Grain Varieties dataset (Google Drive)](https://drive.google.com/file/d/1qThrirX8tdbPOTuPfRv96SFzEEL8aaal/view?usp=sharing)

## Contents

```
Rice Grain Varieties/
└── <Variety>/                       Bea Red, Black rice, Japonica, Pure pilit,
    │                                Red rice, Rice corn white, Tapol pilit, Yellow corn
    ├── <Variety>/frame_0000-0249.jpg   video A — grain piles (720×1280)
    ├── <Variety>/frame_0250-0499.jpg   video B — close-up grains (720×1280)
    ├── photos_2026-11-30/*.jpg         phone photos, new session (1–2 per variety)
    └── augmented/aug_*.jpg             300 augmented crops per variety (augment_new_photos.py)
```

| | per variety | total |
|---|---|---|
| Video frames | 500 | 4,000 |
| Phone photos | 1–2 | 12 |
| Augmented images | 300 | 2,400 |

All samples were bought at Cabadbaran Public Market and photographed on white paper.
Point the training scripts at the dataset with the `RICE_DATASET_DIR` environment variable.

`samples/` holds a few downscaled examples per variety: two video frames, one phone photo and two augmented crops.
