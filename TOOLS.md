### explanation of the scripts on "tools/".

the scripts in there will help you make charts and stems for your own songs if you wanna add them. There will also be a in-game interface for this later on.

# Which do I run?
- **charts from a MIDI (.mid) file:** run `list_tracks.py` and `midchart.py`.
- **stem audio from a MIDI file:** run `list_tracks.py` and `stems_batman.py`. `stems_batman.py` needs a SoundFont (.sf2) file to turn the MIDI notes into actual sound. The closer the .sf2 is to the way the original song was made, the more accurate it'll be.
- **charts from audio stems you already have:** run `flacchart.py`.

# do i need a soundfont file?

Only for `stems_batman.py`. Since a .mid file only says which notes to play and when to play them, the soundfont is the thing that'll actually turn that into audio.

Any general MIDI soundfont will do, though if you manage to get one that was made for your song, it'll sound closer to the original.
- For example, if you have a .mid of an Undertale song, running it with any old soundfont will still bring results similar to the original, but running it with the Undertale soundfont will make it sound exactly like the original.

If you already have the stems, you don't need a soundfont at all.

# Dependencies to run:
setup instructions for all of these are below. If you already have these, skip.

Required for everything:
Python3 + venv

Needed for stems_batman.py:
FluidSynth, FFmpeg, and Soundfont.

python packages needed:
`mido`: list_tracks.py, midchart.py, stems_batman.py
`librosa`, `numpy`: flacchart.py

# Setup:
Run these from the repo root.

**Debian/Ubuntu**

```bash
sudo apt install python3 python3-venv fluidsynth ffmpeg fluid-soundfont-gm
python3 -m venv ~/chart-venv
source ~/chart-venv/bin/activate
pip install -r tools/requirements.txt
```

**if you use arch btw**

```bash
sudo pacman -S --needed python fluidsynth ffmpeg soundfont-fluid
python -m venv ~/chart-venv
source ~/chart-venv/bin/activate
pip install -r tools/requirements.txt
```

### getting stuff from a .mid:
1. run `python tools/list_tracks.py path/to/song.mid` - change path to your song's path
2. place the track numbers in tools/tracks.py. these belong to one specific song.
3. run `python tools/midchart.py path/to/song.mid`. once again, change the path to the path to your song
4. run `python tools/stems_batman.py path/to/song.mid path/to/soundfont.sf2`

for song.mid, you get:
- `song_melody.json`, `song_bass.json`, `song_drums.json`
- `song_melody.ogg`, `song_bass.ogg`, `song_drums.ogg`

if you have .wav and .stem.mid leftovers, you can either delete them or keep them. they don't affect anything.

### getting stuff from audio stems:
stay in the repo root and pass the folder that holds your songs (one folder per song inside it):

```bash
python tools/flacchart.py path/to/songs
```

keynote: the filenames of the stems MUST contain "(Drums)", "(Bass)", "(Other)", or "(Vocals)". .flac, .wav, .ogg, and .mp3 work. 


For steps to add songs to the game, refer to the [README](README.md).

## problems i got a lot of times:
- `externally-managed-environment`: activate the venv before `pip install`
- `ModuleNotFoundError`: venv not active
- `fluidsynth` or `ffmpeg` not found: install them bro
- a stem or chart is silent/empty: check `tools/tracks.py`
- wrong instruments: try another soundfont
