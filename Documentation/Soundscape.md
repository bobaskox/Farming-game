# Greenhill Farm — soundscape

Original synthesized score and effects, made for Greenhill Farm. No external
recordings, samples or melodies. The committed Ogg Vorbis files are reproducible
using `python3 Tools/compose_farm_audio.py` (NumPy, SciPy, ffmpeg). The waltz is
16 measures of harp, flute and a soft bass at 76 BPM. Four ambient loops are
meadow birds, rain, nocturnal insects and winter wind. Rain takes precedence;
winter suppresses insect chirps. A fixed music/ambience/effect player pool is
created only on audible game clients, with no runtime waveform synthesis.
The mix is updated every 120 ms (not every frame), skipping unchanged audio-server
volume writes. Weather transitions fade before switching streams, nighttime and interiors are
quieter, and the existing saved sound level controls everything. Main title,
farm selection, new-game menu, inactive session and mute stop the new layers.
Music begins only after entering a farm, respecting browser audio activation.
Tool sounds are emitted only after accepted actions; batched tool impacts
cannot play simultaneously. Successful animal affection plays a soft harp cue.

No save schema, IDs or animal voice behavior changes. Soundscape players live
under the farm, surviving scene rebuilds, and release their streams on exit.

## Release verification

- `Tests/full_farm.gd::check_soundscape`: starter/full farm, fixed pool,
  resource lengths, looping / no restart, rain/night/winter, indoor attenuation,
  valid and rejected watering, one-shot overlap, mute, title/inactive session,
  unchanged save snapshot and cleanup.
- `Tests/release_performance.gd`: identical normal/full walking, rain/snow
  and completed petting workloads with the new audio pool active on the
  candidate's dummy driver. Baseline remains unchanged. Existing absolute
  budgets and paired 10% limit apply; verifies playing tracks, weather
  transition and pet effect. This measures game-thread overhead, not speakers,
  audio perception or real-device decode/render performance.
- Browser export and save checks remain mandatory. Listening on a phone/PC
  is still needed for subjective mix and tone; no claim of device listening
  from headless tests.
