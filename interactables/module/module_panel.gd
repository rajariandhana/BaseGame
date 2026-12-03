extends Control
class_name ModulePanel

# Base for a Module's mini-game UI. The ModuleHost adds it to the tree, then calls setup().
# Call complete() when the puzzle is solved and request_close() to leave early
# (Esc is handled by the player's ModuleOpen state).

signal completed
signal close_requested

# Seconds the panel stays up after complete() before the host closes it
@export var close_delay: float = 1.0
# Off: the panel stays open after complete() until the player closes it
@export var auto_close: bool = true

var module: Module

# Runs after _ready(), so @onready vars are set
func setup(in_module: Module) -> void:
	module = in_module
	_setup_panel()

# Runs right before the panel is freed
func teardown() -> void:
	_teardown_panel()

# filled with pass so child can override
func _setup_panel() -> void:
	pass

func _teardown_panel() -> void:
	pass

func complete() -> void:
	completed.emit()

func request_close() -> void:
	close_requested.emit()
