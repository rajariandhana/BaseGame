# BaseGame - The game where art, story, music, does not matter
Many game developers (including me) produces an unfinished game. I'm a programmer so I'll try to ignore aestethicsm, gameplay, story, audio, and instead focus on the mechanics.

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

## Inventory
Maybe create another base scene like storage so have multiple places to store items. For example like in Minecraft there is player's inventory, chest, barrel which all of them can be used to store items.
ItemSlot is just a control node while Storage is an Interactable that has both collision, mesh for Player to interact and will open the UI.
Maybe have an ItemData so instead of storing a whole scene just store some data.
ItemSlot -> stores 1 item
	- on hover:
		- equip: if hand not empty swap
		- drop
Storage -> has N ItemSlot or dynamically resize, has UI
Inventory -> explicitly for Player,

## TODO:
- equip will unequip currently equipped into inventory (less inputs to press instead of equip + swap + put in inventory inputs), so inputs will just be equip + put in inventory
- create chests
- make a house, spawn inside, have to find a key to open the door outside, use axe to destroy stuffs.
- must move interactable into root Door node but detect from childs,
- different message prompt according Item hover on different Interactable
- mouse usage guide of item on hover
- crate open animation
- [ESC] -> show controls: [TAB] Inventory, etc?
- [E] Talk / continue / next, yes/no question
- replica of my apartment
- door can reverse open direction
- Talk -> Inputs.Keys.TALK
- IMPORTANT: separate mouse enable disable functionality
- button style theme learn it
- Temporary main menu so can play level 0
- NPC floating, idle, hands, hover above ground, refactor code
- Understand the F out of FSM
- there is a super() function in Godot
- introduce Economy
- create auto template for scripts, reusable
- dialogue state -> UI theme -> upload to itch.io
- grey yellow colo scheme?
- autoload player data? anytime equip/drop -> PlayerData.update() -> Player.inventory.update() maybe?
## Level 0
- shelf, 3 books -> pull all = reveal something?
- UV flashlight -> reveal words in a wall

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

## Game Feel
- shake, recoil
- background loading
- smooth animation
- lighting

## Player States
ray should be independent

## TriggerArea
`TriggerArea` is an `Area3D` on Collision Mask 2 that detects `Player` entering the area. It has an empty `CollisionShape3D` child. Create a new inherited scene, fill the collision, and extend the script (can be saved on the level's directory). Define security gates and actions taken when a player enters through `handle()` which takes the entering `Player`.

### TriggerChangeScene
Implements `TriggerArea` and serves as a way to change scene when a player enters. It is a red carpet like zone inspired from the Pokémon games on generation 4. `TriggerChangeScene.handle()` is not implemented meaning it can do anything and not change scenes specifically, it only acts as a wrapper with the graphics.

## References:
- https://www.youtube.com/watch?v=NJJNWGD25rg (Player)
- https://www.youtube.com/watch?v=QKdyUBjzPmk (Interaction and Ray Cast)
- https://shaggydev.com/2023/10/08/godot-4-state-machines/ (State Machine)
- https://dialogue.nathanhoad.net/ (Dialogue Manager)
