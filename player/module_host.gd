extends CanvasLayer
class_name ModuleHost

# Shows the panel of the Module the player is using.
# Module.interact() calls begin(); the ModuleOpen state's exit() calls close().

@export var moveable: State

var current_module: Module
var current_panel: ModulePanel

func _ready() -> void:
	close()

const OPEN_SOUND: AudioStream = preload("res://audio/sfx/ui/open_panel.wav")
const CLOSE_SOUND: AudioStream = preload("res://audio/sfx/ui/close_panel.wav")

func begin(module: Module) -> void:
	close()
	AudioManager.play_sfx(OPEN_SOUND)
	var panel: Node = module.panel_scene.instantiate()
	if not panel is ModulePanel:
		push_error(module.name, ": panel_scene root must extend ModulePanel")
		panel.free()
		return
	current_module = module
	current_panel = panel
	add_child(current_panel)
	current_panel.completed.connect(_on_panel_completed)
	current_panel.close_requested.connect(end)
	current_panel.setup(module)
	module.is_open = true
	visible = true

func is_open() -> bool:
	return current_panel != null

# Leaves the module, the state change then calls close()
func end() -> void:
	GameManager.get_player().state_machine.change_state(moveable)

func close() -> void:
	visible = false
	if current_panel:
		AudioManager.play_sfx(CLOSE_SOUND)
		current_panel.teardown()
		current_panel.queue_free()
		current_panel = null
	if current_module:
		current_module.is_open = false
		current_module = null

func _on_panel_completed() -> void:
	var panel: ModulePanel = current_panel
	current_module.complete()
	if not panel.auto_close:
		return
	await get_tree().create_timer(panel.close_delay).timeout
	# only if that panel is still showing (it may have been closed with Esc meanwhile)
	if is_instance_valid(panel) and panel == current_panel:
		end()
