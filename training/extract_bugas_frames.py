import os
import zipfile
import shutil
import cv2

# ==============================================================================
# CONFIGURATION
# ==============================================================================
ZIP_PATH = r"C:\Users\Fajardo Fam\Downloads\BUGAS.zip"
EXTRACT_TEMP_DIR = r"C:\Users\Fajardo Fam\Downloads\BUGAS_extracted_temp"
DATASET_DIR = r"D:\Rice Grain Varieties"

# Target resolution para parehas sa daan nga 500 pics (720x1280 portrait)
TARGET_SIZE = (720, 1280)  # (width, height)

# Mapping sa bawat video sa BUGAS.zip ngadto sa saktong variety folder
VIDEO_TO_VARIETY = {
    "IMG_4924.MOV": "Red rice",         # Single reddish-brown grain
    "IMG_4925.MOV": "Black rice",       # Single black/purple-black long grain
    "IMG_4926.MOV": "Yellow corn",      # Golden yellow crushed corn grits
    "IMG_4927.MOV": "Japonica",         # Short, round translucent white grains
    "IMG_4928.MOV": "Pure pilit",       # Opaque chalky-white glutinous grains
    "IMG_4929.MOV": "Rice corn white",  # White crushed corn grits
    "IMG_4930.MOV": "Bea Red",          # Long slender translucent white grains
    "IMG_4931.MOV": "Tapol pilit",      # Mottled purple/dark glutinous grains
}

OLD_FRAMES_TO_KEEP = 250   # frame_0000.jpg .. frame_0249.jpg (250 daan)
NEW_FRAMES_TO_ADD = 250    # frame_0250.jpg .. frame_0499.jpg (250 bag-o)


def get_variety_folder(base_dir: str, variety_name: str) -> str:
    nested = os.path.join(base_dir, variety_name, variety_name)
    if os.path.isdir(nested):
        return nested
    direct = os.path.join(base_dir, variety_name)
    os.makedirs(direct, exist_ok=True)
    return direct


def extract_frames_from_video(video_path: str, output_dir: str, start_index: int, max_frames: int = 250):
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        print(f"[ERROR] Dili ma-open ang video: {video_path}")
        return 0

    total_video_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))

    # Kuhaon nato og 250 evenly-spaced frames gikan sa tibuok video
    if max_frames is not None and total_video_frames > max_frames:
        target_indices = [
            int(round(i * (total_video_frames - 1) / (max_frames - 1)))
            for i in range(max_frames)
        ]
        frame_indices = set(target_indices)
    else:
        frame_indices = None

    saved = 0
    frame_idx = 0

    while True:
        ret, frame = cap.read()
        if not ret:
            break

        if frame_indices is None or frame_idx in frame_indices:
            if TARGET_SIZE is not None:
                frame = cv2.resize(frame, TARGET_SIZE, interpolation=cv2.INTER_AREA)

            out_name = f"frame_{start_index + saved:04d}.jpg"
            out_path = os.path.join(output_dir, out_name)
            cv2.imwrite(out_path, frame)
            saved += 1

            if max_frames is not None and saved >= max_frames:
                break

        frame_idx += 1

    cap.release()
    return saved


def main():
    print(f"1. Gina-extract ang {ZIP_PATH}...")
    os.makedirs(EXTRACT_TEMP_DIR, exist_ok=True)
    with zipfile.ZipFile(ZIP_PATH, 'r') as zf:
        zf.extractall(EXTRACT_TEMP_DIR)

    bugas_video_dir = os.path.join(EXTRACT_TEMP_DIR, "BUGAS")
    if not os.path.isdir(bugas_video_dir):
        bugas_video_dir = EXTRACT_TEMP_DIR

    print(f"2. Nag-prepare og {OLD_FRAMES_TO_KEEP} daan + {NEW_FRAMES_TO_ADD} bag-o = 500 pics bawat variety...\n")

    for video_file, variety_name in VIDEO_TO_VARIETY.items():
        video_path = os.path.join(bugas_video_dir, video_file)
        if not os.path.isfile(video_path):
            print(f"[WARNING] Wala nakit-an ang {video_path}, gi-skip.")
            continue

        target_folder = get_variety_folder(DATASET_DIR, variety_name)

        # 1) Limpyohan ang bisan unsang extra frames >= 500 (frame_0500.jpg pataas)
        for fname in os.listdir(target_folder):
            if fname.startswith("frame_") and fname.lower().endswith(".jpg"):
                try:
                    num = int(fname.replace("frame_", "").replace(".jpg", "").replace(".JPG", ""))
                    if num >= 500:
                        os.remove(os.path.join(target_folder, fname))
                except ValueError:
                    pass

        # 2) Ang frame_0000.jpg .. frame_0249.jpg (250 daan) nabilin na daan;
        #    I-overwrite ang frame_0250.jpg .. frame_0499.jpg og 250 ka bag-ong frames gikan sa video
        saved_count = extract_frames_from_video(
            video_path=video_path,
            output_dir=target_folder,
            start_index=OLD_FRAMES_TO_KEEP,
            max_frames=NEW_FRAMES_TO_ADD,
        )

        final_files = [
            f for f in os.listdir(target_folder)
            if f.lower().endswith(('.jpg', '.jpeg', '.png'))
        ]
        print(
            f"✔ {variety_name:16s} <- {video_file} | "
            f"Daan: 250 (frame_0000..0249) | "
            f"Bag-o: {saved_count} (frame_0250..0499) | "
            f"Total sa folder: {len(final_files)}"
        )

    shutil.rmtree(EXTRACT_TEMP_DIR, ignore_errors=True)
    print("\nHuman na! Eksakto 500 ka pictures (250 daan + 250 bag-o) na bawat variety.")


if __name__ == "__main__":
    main()
