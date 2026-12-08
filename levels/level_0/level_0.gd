extends Node3D

# Level 0, the recruitment test: wires the puzzles to GameManager's progress flags.
#   bookshelf (Harry Potter books) -> slides away from the vault door
#   vault code: red circle, green triangle, blue square = 9, 3, 4
#     red circle 9: the painting of nine red apples above the sofa
#     green triangle 3: three triangles in green UV ink on the ceiling (desk key under the sofa's
#       right cushion -> locked drawer -> UV flashlight -> lights off)
#     blue square 4: a card with four blue squares in the balance scale's drawer, which pops out when the
#       right pan balances the 900 g weight (snow globe 500 + paperweight 400;
#       the candle 100 and hourglass 200 are decoys; no other mix makes 900)
#   vault -> recruitment file + door key -> locked door -> lab (empty for now) -> exit at its far wall

@onready var shelf: Node = $Shelf1
@onready var vault_door: Module = $Vault/VaultDoor
@onready var files: Item = $Vault/Files
# "Level 0 complete" on the lab's far wall, shown once the recruitment file is taken
@onready var complete_sign: Node3D = $Lab/CompleteSign

const MUSIC: AudioStream = preload("res://audio/music/level_0_study.ogg")

func _ready() -> void:
	GameManager.reset_level_0()
	AudioManager.play_music(MUSIC)
	shelf.opened.connect(func() -> void: GameManager.shelf_open = true)
	vault_door.solved.connect(func(_module: Module) -> void: GameManager.vault_open = true)
	files.taken.connect(func() -> void:
		GameManager.found_files = true
		complete_sign.visible = true)

# Light switch target (with the lamp): ambient light follows the lamp, so the room
# goes properly dark with it off
const AMBIENT_ON: float = 0.45
const AMBIENT_OFF: float = 0.04

func set_on(on: bool) -> void:
	var environment: Environment = $WorldEnvironment.environment
	environment.ambient_light_energy = AMBIENT_ON if on else AMBIENT_OFF
