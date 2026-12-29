import sys

import mido

if len(sys.argv) != 2:
    sys.exit("usage: python list_tracks.py song.mid")

mid = mido.MidiFile(sys.argv[1])
for i, track in enumerate(mid.tracks):
    notes = [m for m in track if m.type == "note_on" and m.velocity > 0]
    channels = sorted({m.channel for m in notes})
    print(f"Track {i}: '{track.name}' | {len(notes)} notes | channels: {channels}")
