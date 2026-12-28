import subprocess
import sys
from pathlib import Path

import mido

from tracks import GROUPS


def filter_tracks(mid, keep_tracks):
    new_mid = mido.MidiFile(type=mid.type, ticks_per_beat=mid.ticks_per_beat)
    for i, track in enumerate(mid.tracks):
        new_track = mido.MidiTrack()
        skipped = 0
        for msg in track:
            if i in keep_tracks or msg.is_meta:
                new_track.append(msg.copy(time=msg.time + skipped))
                skipped = 0
            else:
                skipped += msg.time
        new_mid.tracks.append(new_track)
    return new_mid


def render_stem(mid, soundfont, keep_tracks, base):
    midi_path, wav_path, ogg_path = (f"{base}{ext}" for ext in (".stem.mid", ".wav", ".ogg"))
    filter_tracks(mid, keep_tracks).save(midi_path)
    subprocess.run(
        ["fluidsynth", "-ni", "-F", wav_path, "-r", "44100", soundfont, midi_path],
        check=True,
    )
    subprocess.run(
        ["ffmpeg", "-y", "-i", wav_path, "-vn", "-ar", "44100",
         "-c:a", "libvorbis", "-q:a", "6", ogg_path],
        check=True,
    )
    print(f"Saved {ogg_path}")


def main():
    if len(sys.argv) != 3:
        sys.exit("usage: python stems_batman.py song.mid soundfont.sf2")
    source = Path(sys.argv[1])
    mid = mido.MidiFile(source)
    for name, indices in GROUPS.items():
        render_stem(mid, sys.argv[2], indices, source.with_name(f"{source.stem}_{name}"))


if __name__ == "__main__":
    main()
