extends Interactable
class_name Module

# An object that opens a mini-game panel when interacted with (e.g. a puzzle).
# The panel (a ModulePanel scene) is created by the player's ModuleHost on open and
# freed on close, so puzzle progress lives here in `state`, not in the panel.

@export var panel_scene: PackedScene
@export var open_prompt: String = "Use"
# Set to keep the module solved across scene changes (stored in GameManager,
# only while GameManager.REMEMBER_SOLVED_MODULES is on)
@export var module_id: String
# Each target gets on_module_solved(module) called when this module is solved
@export var targets: Array[Node] = []

signal solved(module: Module)

var is_solved: bool = false
# True while this module's panel is showing
var is_open: bool = false
# Puzzle progress, owned by the panel's script
var state: Dictionary = {}

# child must not use _ready_interactable()
# use _ready_module() instead
func _ready_interactable() -> void:
	interactions[Inputs.Keys.E] = open_prompt
	_ready_module()
	if remembers_solved() and GameManager.solved_modules.has(module_id):
		# deferred so targets elsewhere in the scene are ready too
		complete.call_deferred()
func _ready_module() -> void:
	pass

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.E and can_open():
		GameManager.get_player().module_host.begin(self)

func remembers_solved() -> bool:
	return GameManager.REMEMBER_SOLVED_MODULES and not module_id.is_empty()

func can_open() -> bool:
	return not is_solved and panel_scene != null

func get_focus() -> Focus:
	return Focus.MODULE if is_open else Focus.NONE

func complete() -> void:
	if is_solved:
		return
	is_solved = true
	interactions.erase(Inputs.Keys.E)
	if remembers_solved():
		GameManager.solved_modules[module_id] = true
	_on_solved()
	solved.emit(self)
	for target: Node in targets:
		if target and target.has_method("on_module_solved"):
			target.on_module_solved(self)

# filled with pass so child can override
func _on_solved() -> void:
	pass
