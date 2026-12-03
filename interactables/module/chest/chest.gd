extends Module

# A wooden chest locked with a three-dial combination (the combination lock's 3D
# panel). Dialling `code` swings the lid open. While shut, one box collision covers
# the whole chest so the things inside can't be reached; once open, only the
# walls and bottom collide, so items inside can be picked up.

@export var code: String = "934"

const OPEN_ANGLE: float = 105.0
const OPEN_TIME: float = 0.8
# How bright the chest is with the lights off (see set_on)
const DARK: float = 0.2

@onready var lid: Node3D = $Lid
@onready var closed_shape: CollisionShape3D = $ClosedShape
@onready var open_shapes: Array[Node] = find_children("Open*", "CollisionShape3D", false)

func _ready_module() -> void:
	closed_shape.disabled = false
	for shape: CollisionShape3D in open_shapes:
		shape.disabled = true

func _on_solved() -> void:
	closed_shape.disabled = true
	for shape: CollisionShape3D in open_shapes:
		shape.disabled = false
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(lid, "rotation:x", deg_to_rad(-OPEN_ANGLE), OPEN_TIME)

# Light switch target: dims the chest with the lights off
func set_on(on: bool) -> void:
	var tint: Color = Color.WHITE if on else Color(DARK, DARK, DARK)
	# the chest's materials are local to each chest and shared between its meshes,
	# so each is tinted once, from the colour it started with
	var done: Dictionary = {}
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		var material: Material = mesh.surface_get_material(0) if mesh else null
		if not material is StandardMaterial3D or done.has(material):
			continue
		done[material] = true
		if not material.has_meta("_base_color"):
			material.set_meta("_base_color", material.albedo_color)
		material.albedo_color = material.get_meta("_base_color") * tint
