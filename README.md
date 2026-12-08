<p align="center"><img src="UI/icon.png" alt="BaseGame icon" width="128"></p>

# BaseGame
Many game developers (including me) have great ideas to create their own game but ended up with an unfinished abandoned project. A game not only comprises from lines of codes, it has art, music, storyline, aspects which are impossible for me alone to master.

This project is not meant of creating a game. As a programmer, BaseGame serves as a space for me to built systems, learning and understanding how game mechanics work in a 3D environment.

Check out [basegame.ralfazza.com](https://basegame.ralfazza.com) to play demo levels created using the systems I've built.

## Player
Player has a RayCast in the middle of the camera / crosshair. When RayCast collided with Interactable it will act accordingly. `Interactable.interact(action, body)` can have different outcomes according to `action`.

## Interactable
The base class for anything that the Player's raycast can interact with. `Interactable` extends `CollisionObject3D`. For each instance of Interactable modify the `interactions` dictionary to determine the input keys used to interact with the object and `interact()` to determine the action for each input.

## Item
The base class for `Item` extends `Interactable` and has a default interaction of picking up objects. `Item` are for objects that can be picked by the player. By default (through `_init_interactable()`), the collision layer of the Item will be overrided. Use `RigidBody3D` as the root scene so it can simulate physics (being dropped following gravity). It won't collide physically with other Items and Player.
To create an object create a new scene with `RigidBody3D` or `StaticBody3D` as root, create `MeshInstance3D` for visual and `CollisionShape3D` to determine the collision shape (how it will collide with the world and the size of it being detectable by Player). Create a new script that extends `Item` and attach it to the root, this will be the script where you can write custom behaviour for the object.

### Using Item
When an Item is equipped (currently at Player's hand) it can be used with different behaviour according to the input being used and to what object the Player is currently looking at. By default there are 4 types of use available.
| Inputs.Keys | Player raycast | Handler function | Description |
| - | - | - | - |
| `USE_PRIMARY` | `Interactable` | `use_primary_on_object(target: Interactable)` | Item is equipped and left click on Interactable |
| `USE_PRIMARY` | not `Interactable` | `use_primary()` | Item is equipped and left click on anything |
| `USE_SECONDARY` | `Interactable` | `use_secondary_on_object(target: Interactable)` | Item is equipped and right click on Interactable |
| `USE_SECONDARY` | not `Interactable` | `use_secondary()` | Item is equipped and right click on anything |

Since `target` is also passed to handler we can affect the target as well.

## Inventory - ItemData, ItemDB, Inventory, Storage, ItemSlot
The inventory keeps what the Player carries: one item in hand (**Equipped**) and up to 10 (by default) put away (**Storage**). Press `Tab` to open inventory.

### ItemData and ItemDB
Every item has an `ItemData` resource (`items/<id>/<id>.tres`) with its `id`, `display_name`, `description`, `scene`, and `icon`. The `ItemDB` autoload loads every `.tres` under `res://items` at startup, and `ItemDB.get_item(id)` returns it. An `Item` points to its data through `item_ID`, so the inventory can show an item's name and icon without the item being in the scene. Icons are rendered from the item scenes by `tools/render_item_icons.tscn`. Run it again after changing a model.

### Inventory, Storage and ItemSlot
- `Inventory` (a `CanvasLayer` on the Player) has the **Equipped** slot and a `Storage`. It only handles the UI and the data. The Player moves the actual item nodes. The Player connects its handlers once with `Inventory.bind_functions(...)`.
- `Storage` is a list of `ItemSlot`s keyed by slot ID, at most `MAX_SIZE` (10). `insert()` returns the new slot ID, or `-1` when it's full.
- `ItemSlot` shows an item's icon and name. Right-click it for a menu: **Equip** / **Drop** on a stored item, **Unequip** / **Drop** on the equipped one.

### Stowing keeps the item
Putting an item away doesn't free it: the node is taken out of the scene tree and kept in `Inventory.stowed[slot_ID]`. Taking it back out (equip or drop) reuses that same node, so per-instance state survives, e.g. a key's `door_id` or its own name ("Desk Key" rather than the ItemData's "Door Key"). If a slot has no stowed node, a new one is instantiated from `ItemData.scene`.

| Action | How | What happens |
| - | - | - |
| Pick up | `F` on an item in the world | Goes into Storage. If Storage is full it stays where it is. |
| Equip | `E` on an item in the world, or **Equip** in a stored slot's menu | Goes into the Player's hand. Whatever was held moves into Storage (dropped if Storage is full). |
| Unequip | **Unequip** in the equipped slot's menu | Held item moves into Storage. If Storage is full it stays in hand. |
| Drop | `Q` while holding, or **Drop** in a slot's menu | Set down on the surface being aimed at (within 2 m), otherwise tossed gently forward. |

A held item is frozen and has its collisions turned off and restored when dropped. `Item.drop_rotation_degrees` sets how it rests when dropped (e.g. a sword lies on its side), and `Item.placeable = false` makes it always be tossed instead of placed. `hold_position`, `hold_rotation_degrees` and `hold_scale` set how it sits in the hand.

## Dialogue System - Dialogue Manager, Talkable, DialoguePanel
Dialogue is written with the [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) addon (v4.2.0, needs Godot 4.7, in `addons/dialogue_manager`). Each conversation is a plain-text `.dialogue` file (e.g. `dialogues/pocong.dialogue`), edited in the **Dialogue** tab at the top of the editor. Dialogue Manager works out which line comes next; `DialoguePanel` only shows it.

A "person" to talk to inherits `Talkable` and sets `dialogue` (the `.dialogue` file) and `cue` (the section to start from, default `start`). `display_name` is used as the speaker when a line has no `Name:` prefix.

```
using GameManager

~ start
Computer: Welcome to Level 0
=> ask_name

~ ask_name
Computer: May I know who I'm speaking with? [next=0]
$> ask_text("player_name")
Computer: Oh so your name is {{player_name}}?
- Correct
- No => ask_name
Computer: Nice to meet you!
=> END
```

| Syntax | Meaning |
| - | - |
| `~ name` | Start of a section; `=> name` jumps to it, `=> END` ends the conversation |
| `Name: text` | A line said by `Name` |
| `- text` | A choice, shown as buttons; indented lines under it run only when picked |
| `if` / `elif` / `else`, `- text [if cond /]` | Conditional lines and choices |
| `$> thing = value`, `$> do_something()` | Change game state or call a function; the dialogue waits for it to finish |
| `{{player_name}}` | Insert a value into the text |
| `[next=0]`, `[next=2]`, `[next=auto]` | Move on by itself instead of waiting for [E] |
| `using GameManager` | Read/write `GameManager` properties by name (e.g. `player_name`) |

`DialoguePanel` keeps its own state machine for the UI: `Printing` shows a line, `WaitNext` waits for [E], `WaitMCQ` shows the choices, `WaitOEQ` shows the text input, `Idle` while Dialogue Manager is working.

To let the player type an answer, call `$> ask_text("property")` from the dialogue: it opens the text input, waits for the player and stores the text on `GameManager` under that property (`player_name`, `player_gender`). Add the property to `game_manager.gd` first. These answers are kept in memory only.

## NPC
`NPC` (`interactables/NPC/npc.tscn`) is a ready made `Talkable` person. They have round bald head with a pixel art face, a short torso and two floating hands. They wobble up and down. Drop the scene into a level, set `dialogue` (and `cue`), and the player can press [E] to talk to it.

| Export | Default | Meaning |
| - | - | - |
| `skin_index` | `-1` | Head and hand colour from `NPCPalette.SKINS` (10 soft, non-human tones). `-1` picks one at random each time the level loads |
| `shirt_index` | `-1` | Torso colour from `NPCPalette.SHIRTS` (7 darker tones, so the head stands out); `-1` is random |
| `expression` | `neutral` | The face shown when nothing else sets one: `neutral`, `happy`, `sad`, `angry` or `surprised` |

Each NPC gets its own materials, so instances never share colours.

### Faces and expressions
The face is a pixel-art texture on a sphere just outside the head. Every expression has two frames in `interactables/NPC/faces/`, `<name>.png` (mouth closed) and `<name>_talk.png` (mouth open). While a line is printing, `DialoguePanel` plays the NPC's `talking` animation, which flips between the two.

To change the face from dialogue, add the expression as a tag at the start of the line. It stays until another tag changes it, and goes back to the NPC's `expression` when the conversation ends:
```
Professor Oak: [#happy] Welcome to the world of Pokemon!
Professor Oak: [#surprised] Oh so you are a {{player_gender}}.
```
Unknown tags are ignored. To add an expression, draw both frames into `faces/` and add an entry to `NPC.FACES`.

## Audio - AudioManager, SoundData
Every sound goes through the `AudioManager` autoload (`audio/audio_manager.gd`).

### Buses
```
Master         fixed at 100%, not a setting
├── Music      level music, crossfades between tracks
└── SFX
    ├── World  doors, items, footsteps
    ├── UI     clicks, panels
    └── Voice  dialogue blips
```
The player sets Music and SFX on the Audio tab of the [Esc] menu. Each slider has five steps: 0, 25, 50, 75 and 100%. Setting a slider to 0 mutes that bus. Volumes are saved to `user://settings.cfg`. By default:
* Music gets quieter while a conversation is open.
* Music is muffled while the pause menu is open.
* Game goes silent when its window loses focus.
* Every button in the game clicks when pressed.

### Playing sounds
| Call | Use |
| - | - |
| `AudioManager.play_sfx(sound)` | Plays a sound flat, for UI and the player's own sounds |
| `AudioManager.play_sfx(sound, global_position)` | Plays a 3D sound at that point |
| `AudioManager.play_music(stream)` | Crossfades to a track. Asking for the track already playing does nothing, so a level can call it in `_ready()` |

`sound` is either a plain `AudioStream` (a `.wav`/`.ogg`) or a `SoundData` resource (`.tres`). A `SoundData` holds:
* several variations, picked at random and never the same one twice in a row;
* a volume;
* a pitch range;
* a bus;
* a cooldown, so a sound can't stack on itself.

Use a `SoundData` for anything played often, such as footsteps, impacts and clicks.

### Pools
A player node (`AudioStreamPlayer` or `AudioStreamPlayer3D`) plays one sound at a time. Instead of creating a node for every sound, `AudioManager` creates a fixed set of players at startup and reuses them:
* `POOL_2D` (8): flat players, for sounds played without a position.
* `POOL_3D` (16): 3D players, moved to the position given to `play_sfx`. These sounds get quieter with distance and stop at the sound's `max_distance`, in metres.

Each call takes the next player in turn, going back to the first after the last. If every player is busy, the oldest sound is cut off. The pool size is the most sounds of each kind that can play at once. Raise it if sounds start cutting each other off.

### Footsteps
The player steps about every 1.9 m on the floor and once on landing. A floor picks its sound through metadata: `footstep = "tile"` plays tile steps, and anything else plays wood. To set it, add the metadata in the Inspector, or call `set_meta(&"footstep", "tile")` on floors built in code.

### Files
```
audio/
├── music/         one .ogg per level or menu (looping)
└── sfx/           shared sounds: ui/, player/, world/, voice/ (+ their SoundData .tres)
```
A sound that belongs to one object sits next to that object, for example `vault_door/vault_open.wav`. All current audio is synthesised by `tools/generate_audio.py` (`python3 tools/generate_audio.py [name filter]`). `audio/CREDITS.md` lists where each file comes from.

## TriggerArea
`TriggerArea` is an `Area3D` on Collision Mask 2 that detects `Player` entering the area. It has an empty `CollisionShape3D` child. Create a new inherited scene, fill the collision, and extend the script (can be saved on the level's directory). Define security gates and actions taken when a player enters through `handle()` which takes the entering `Player`.

### TriggerChangeScene
Implements `TriggerArea` and serves as a way to change scene when a player enters. It is a red carpet like zone inspired from the Pokémon games on generation 4. `TriggerChangeScene.handle()` is not implemented meaning it can do anything and not change scenes specifically, it only acts as a wrapper with the graphics.

## References:
- https://www.youtube.com/watch?v=NJJNWGD25rg (Player)
- https://www.youtube.com/watch?v=QKdyUBjzPmk (Interaction and Ray Cast)
- https://shaggydev.com/2023/10/08/godot-4-state-machines/ (State Machine)
- https://dialogue.nathanhoad.net/ (Dialogue Manager)
