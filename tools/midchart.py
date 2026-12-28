import json
import sys
from pathlib import Path

import mido

from tracks import GROUPS


def build_tempo_map(mid):
    events = []
    for track in mid.tracks:
        abs_ticks = 0
        for msg in track:
            abs_ticks += msg.time
            if msg.type == "set_tempo":
                events.append((abs_ticks, msg.tempo))
    events.sort(key=lambda x: x[0])
    if not events or events[0][0] > 0:
        events.insert(0, (0, 500000))
    return events


def ticks_to_ms(target_tick, tempo_map, ticks_per_beat):
    total_sec = 0.0
    for i, (tick, tempo) in enumerate(tempo_map):
        next_tick = tempo_map[i + 1][0] if i + 1 < len(tempo_map) else target_tick
        if target_tick <= tick:
            break
        span = min(target_tick, next_tick) - tick
        total_sec += mido.tick2second(span, ticks_per_beat, tempo)
    return round(total_sec * 1000)


def export_group(mid, tempo_map, track_indices, out_file, num_lanes=4):
    raw_notes = []
    for idx in track_indices:
        if idx >= len(mid.tracks):
            print(f"Skipping track {idx}: this MIDI only has {len(mid.tracks)} tracks")
            continue
        abs_ticks = 0
        active = {}
        for msg in mid.tracks[idx]:
            abs_ticks += msg.time
            if msg.type not in ("note_on", "note_off"):
                continue
            key = (msg.channel, msg.note)
            if msg.type == "note_on" and msg.velocity > 0:
                active[key] = abs_ticks
            elif key in active:
                start_ms = ticks_to_ms(active.pop(key), tempo_map, mid.ticks_per_beat)
                duration = ticks_to_ms(abs_ticks, tempo_map, mid.ticks_per_beat) - start_ms
                sustain = duration if duration >= 180 else 0
                raw_notes.append((start_ms, msg.note % num_lanes, sustain))

    raw_notes.sort(key=lambda x: (x[0], x[1]))
    cleaned = []
    seen = set()
    for start_ms, lane, sustain in raw_notes:
        key = (round(start_ms / 15), lane)
        if key not in seen:
            seen.add(key)
            cleaned.append([start_ms, lane, sustain])

    with open(out_file, "w") as f:
        json.dump({"notes": cleaned}, f, indent=2)
    print(f"Saved {len(cleaned)} notes -> {out_file}")


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: python midchart.py song.mid")
    source = Path(sys.argv[1])
    mid = mido.MidiFile(source)
    tempo_map = build_tempo_map(mid)
    for name, indices in GROUPS.items():
        out_file = source.with_name(f"{source.stem}_{name}.json")
        export_group(mid, tempo_map, indices, out_file)


if __name__ == "__main__":
    main()
