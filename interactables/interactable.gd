extends CollisionObject3D
class_name Interactable

@export var display_name: String
@export var hover_message: String
# Key is input map, Value is default description
@export var interactions: Dictionary[Inputs.Keys, String]

# child must not use built in _init() and or _ready()
# use _init_interactable() _ready_interactable() instead
func _init() -> void:
	_init_interactable()
func _ready() -> void:
	if display_name == null or display_name == "":
		display_name = name
	#print(display_name)
	_ready_interactable()
func _init_interactable() -> void:
	pass
func _ready_interactable() -> void:
	pass

func mouse_button_to_text(button: int) -> String:
	match button:
		MOUSE_BUTTON_LEFT:
			return "LMB"
		MOUSE_BUTTON_RIGHT:
			return "RMB"
		MOUSE_BUTTON_MIDDLE:
			return "MMB"
		MOUSE_BUTTON_WHEEL_UP:
			return "Wheel Up"
		MOUSE_BUTTON_WHEEL_DOWN:
			return "Wheel Down"
		_:
			return "Mouse %d" % button

func get_action_key_name(action) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return event.as_text_physical_keycode()
			break
		elif event is InputEventMouseButton:
			return mouse_button_to_text(event.button_index)
	return ""

func get_prompt():
	var lines := []
	if hover_message:
		lines.append(hover_message)
	else:
		lines.append(display_name)
	for input_key in interactions.keys():
		var input_value = Utils.input_map_value(input_key)
		if interactions[input_key] == "":
			continue
		var msg = "[" + get_action_key_name(input_value) + "] " + interactions[input_key]
		lines.append(msg)
	return "\n".join(lines)

func interact(action: Inputs.Keys, body):
	print(Utils.input_map_value(action), " on ", name)

# What the player switches to after interacting; the interaction ray maps it to a player State
enum Focus { NONE, DIALOGUE, MODULE }

func get_focus() -> Focus:
	return Focus.NONE

# Physics layer 4 is used by moving parts (doors, drawers, panels) while they swing or
# slide: the player's body doesn't collide with it, but the interaction ray still does.
const MOVING_COLLISION_LAYER: int = 1 << (4 - 1)
var _resting_collision_layer: int = -1

func set_moving(moving: bool) -> void:
	if moving:
		if _resting_collision_layer == -1:
			_resting_collision_layer = collision_layer
		collision_layer = MOVING_COLLISION_LAYER
	elif _resting_collision_layer != -1:
		collision_layer = _resting_collision_layer
		_resting_collision_layer = -1

func hover_enter(body):
	pass
func hover_exit(body):
	pass

# Hover highlight: the interaction ray calls highlight()/unhighlight().
# Applied as a material overlay on this node's meshes (child Interactables are skipped,
# they highlight themselves). An existing overlay (e.g. Utils.set_overlay_color) is kept
# and the highlight is chained after it.
const HIGHLIGHT_MATERIAL: Material = preload("res://world/materials/highlight.tres")

@export var highlight_on_hover: bool = true

# GeometryInstance3D -> [original overlay, overlay we applied]
var _highlighted: Dictionary = {}

func highlight() -> void:
	if not highlight_on_hover or not _highlighted.is_empty():
		return
	for geometry: GeometryInstance3D in _highlight_targets(self):
		var original: Material = geometry.material_overlay
		var applied: Material = HIGHLIGHT_MATERIAL
		if original:
			applied = original.duplicate()
			applied.next_pass = HIGHLIGHT_MATERIAL
		geometry.material_overlay = applied
		_highlighted[geometry] = [original, applied]

func unhighlight() -> void:
	for geometry: GeometryInstance3D in _highlighted:
		# leave it alone if something else replaced the overlay meanwhile
		if is_instance_valid(geometry) and geometry.material_overlay == _highlighted[geometry][1]:
			geometry.material_overlay = _highlighted[geometry][0]
	_highlighted.clear()

func _highlight_targets(node: Node) -> Array[GeometryInstance3D]:
	var targets: Array[GeometryInstance3D] = []
	for child: Node in node.get_children():
		if child is Interactable:
			continue
		if child is CSGShape3D:
			targets.append(child)
			continue
		if child is MeshInstance3D:
			targets.append(child)
		targets.append_array(_highlight_targets(child))
	return targets
