# Audio drop-in folder

Put sound files here. The game uses a file when it exists and falls back to the old
synth beep (for effects) or silence (for music) when it does not. Formats: `.ogg` (best
for the web build), `.mp3` or `.wav`. After adding files, open the project in the Godot
editor once so it imports them, then export.

## bgm/ — background music (loops automatically, crossfades between tracks)

| File | Plays when |
|---|---|
| `zone0` `zone1` `zone2` | open grounds of zone 0 / 1 / 2 (zone 2 is the boss lair) |
| `market` | in the market |
| `dungeon` | inside a school building floor |
| `dungeon_boss` | on a building's boss floor |

Make the loop seamless (trim to a bar boundary) before importing.

## sfx/ — sound effects

Names go from specific to general: `skill2_sword` is tried first, then `skill2`.
So `skill2.ogg` alone covers all four jobs, and `skill2_axe.ogg` overrides just the axe.

| File | Plays when |
|---|---|
| `skill0` … `skill9`, optionally `_sword` `_axe` `_bow` `_mage` | a hero casts that skill slot (slots 8–9 are the buffs) |
| `hit` / `crit` | a monster is hit / critically hit |
| `boss_spawn` | the boss lair is entered |
| `ui_click` | any button is pressed |

Other beeps (forge, level-up, pickups …) still use the synth. To replace one, change its
`Sfx.play(...)` call to `Sfx.cue('your_name', ...)` with the same arguments and add
`your_name.ogg` here.
