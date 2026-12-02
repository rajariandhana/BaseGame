@tool
extends StaticBody3D
class_name Stairs

# A straight flight of stairs going down along local +Z. The origin is the top
# edge, level with the floor above; the last step lands on a floor that is
# (steps + 1) * rise lower. Each step is a solid block down to that floor.
# The player walks on an invisible ramp along the back edges of the steps, since
# a CharacterBody3D can't climb step edges on its own.

@export var steps: int = 17:
	set(value):
		steps = max(value, 1)
		rebuild()
@export var rise: float = 0.2:
	set(value):
		rise = value
		rebuild()
@export var run: float = 0.27:
	set(value):
		run = value
		rebuild()
@export var width: float = 1.2:
	set(value):
		width = value
		rebuild()
@export var color: Color = Color(0.55, 0.38, 0.24):
	set(value):
		color = value
		rebuild()

const RAMP_THICKNESS: float = 0.1
const GENERATED_GROUP: StringName = &"_stairs_generated"

func _ready() -> void:
	rebuild()

# How far below the origin the floor at the bottom is
func get_drop() -> float:
	return (steps + 1) * rise

func get_length() -> float:
	return (steps + 1) * run

func rebuild() -> void:
	if not is_node_ready():
		return
	for child in get_children():
		if child.is_in_group(GENERATED_GROUP):
			remove_child(child)
			child.queue_free()

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	var drop: float = get_drop()
	for i in steps:
		var top: float = -(i + 1) * rise
		var height: float = drop + top
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width, height, run)
		var step := MeshInstance3D.new()
		step.name = "Step%d" % (i + 1)
		step.mesh = mesh
		step.material_override = material
		step.position = Vector3(0, top - height / 2, (i + 0.5) * run)
		add_generated(step)

	# ramp from the top edge (0, 0) to where the bottom floor starts
	var length: float = get_length()
	var slope := Vector2(length, -drop)
	var box := BoxShape3D.new()
	box.size = Vector3(width, RAMP_THICKNESS, slope.length())
	var ramp := CollisionShape3D.new()
	ramp.name = "Ramp"
	ramp.shape = box
	var angle: float = atan2(drop, length)
	# tilts the box's +Z down the slope; its +Y becomes `normal`
	ramp.rotation.x = angle
	# centre of the slope line, pushed down half the thickness so the top face is on the line
	var normal := Vector3(0, cos(angle), sin(angle))
	ramp.position = Vector3(0, -drop / 2, length / 2) - normal * RAMP_THICKNESS / 2
	add_generated(ramp)

func add_generated(node: Node) -> void:
	node.add_to_group(GENERATED_GROUP)
	# no owner, so the generated parts are never saved into the scene file
	add_child(node, true)
