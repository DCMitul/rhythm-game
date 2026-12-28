import json
import os
import sys

import librosa
import numpy as np

AUDIO_TYPES = (".flac", ".wav", ".ogg", ".mp3")


def detect_stem_type(filename: str):
    lower = filename.lower()
    if "(drums)" in lower:
        return "drums"
    if "(bass)" in lower:
        return "bass"
    if "(other)" in lower:
        return "synth"
    if "(vocals)" in lower:
        return "melody"
    return None


def stem_to_chart(audio_path: str, min_gap_ms: int = 140):
    y, sr = librosa.load(audio_path, sr=22050, mono=True)

    tempo, beat_frames = librosa.beat.beat_track(y=y, sr=sr)
    bpm = float(tempo[0]) if isinstance(tempo, np.ndarray) else float(tempo)
    bpm = bpm if bpm > 40 else 120.0

    first_beat_ms = float(librosa.frames_to_time(beat_frames[0], sr=sr) * 1000.0) if len(beat_frames) else 0.0
    sixteenth_ms = (60000.0 / bpm) / 4.0

    onset_frames = librosa.onset.onset_detect(y=y, sr=sr, backtrack=True, delta=0.08)
    onset_times_ms = librosa.frames_to_time(onset_frames, sr=sr) * 1000.0

    centroid = librosa.feature.spectral_centroid(y=y, sr=sr)[0]
    valid_centroids = centroid[onset_frames] if len(onset_frames) else np.array([1000.0])
    q25, q50, q75 = np.percentile(valid_centroids, [25, 50, 75])

    notes = []
    last_time = -9999
    last_lane = -1

    for frame, raw_ms in zip(onset_frames, onset_times_ms):
        snapped_ms = int(round(first_beat_ms + round((raw_ms - first_beat_ms) / sixteenth_ms) * sixteenth_ms))

        if snapped_ms < 1500 or (snapped_ms - last_time) < min_gap_ms:
            continue

        c = centroid[frame]
        if c < q25:
            lane = 0
        elif c < q50:
            lane = 1
        elif c < q75:
            lane = 2
        else:
            lane = 3

        if lane == last_lane and (snapped_ms - last_time) < 260:
            lane = (lane + 1) % 4

        notes.append([snapped_ms, lane, 0])
        last_time = snapped_ms
        last_lane = lane

    return {"notes": notes}


def make_slug(name: str):
    slug = name.lower().replace(" ", "_").replace("-", "_").replace("'", "")
    while "__" in slug:
        slug = slug.replace("__", "_")
    return slug


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: python flacchart.py songs_folder")
    base_dir = sys.argv[1]

    for song_dir in sorted(os.listdir(base_dir)):
        full_dir = os.path.join(base_dir, song_dir)
        if not os.path.isdir(full_dir):
            continue

        done = set()
        for fname in sorted(os.listdir(full_dir)):
            if not fname.lower().endswith(AUDIO_TYPES):
                continue
            inst = detect_stem_type(fname)
            if not inst:
                continue
            if inst in done:
                print(f"Skipping {fname}: already made a {inst} chart for {song_dir}")
                continue
            done.add(inst)

            chart = stem_to_chart(os.path.join(full_dir, fname))
            out_path = os.path.join(full_dir, f"{make_slug(song_dir)}_{inst}.json")
            with open(out_path, "w") as f:
                json.dump(chart, f, indent=2)
            print(f"Wrote {out_path} ({len(chart['notes'])} notes)")


if __name__ == "__main__":
    main()
