# Audio credits

Add one line per file or pack when you add it: file(s), source, author, licence.

## Generated in-house
Every sound below was synthesized from scratch by `tools/generate_audio.py` (sine
waves, filtered noise and envelopes, no samples). They are original to BaseGame,
so there's nothing to credit. Edit a recipe in that script and rerun it to change one.

| Files | Notes |
| - | - |
| `audio/music/main_menu.ogg` | Calm loop, C major, 72 BPM, 53 s |
| `audio/music/level_0_study.ogg` | Mystery / spy loop, D minor, 96 BPM swung, 40 s |
| `audio/sfx/ui/*.wav` | Clicks, panel open / close, deny |
| `audio/sfx/player/footstep_{wood,tile}_01-04.wav` | Four variations each |
| `audio/sfx/world/*.wav` | Doors, unlock, drawers, light switch, pickup, soft impacts, lock dial tick |
| `audio/sfx/voice/talk_blip_01-03.wav` | Dialogue blips |
| `interactables/module/vault_door/vault_open.wav` | Vault door opening |
| `levels/level_0/bookshelf_slide.wav` | The Level 0 bookcase sliding open (3 s) |

`audio/sfx/**/*.tres` are `SoundData` resources grouping these files (random pick, pitch, bus).

## From other sources
_None yet._
