@tool
extends StaticBody3D
class_name RoomWall

# A wall with white trim: a baseboard (skirting board) along the floor and a
# crown moulding along the ceiling. The trim sticks out from the wall face so it
# reads as its own piece instead of a painted stripe. Set `size` instead of
# scaling the node, so the trim keeps its real height and depth.
# The origin sits at the bottom centre of the wall, like world/wall/wall.tscn.

@export var size: Vector3 = Vector3(4, 4, 0.2):
	set(value):
		size = value
		rebuild()
@export var wall_color: Color = Color(0.29, 0.19, 0.13):
	set(value):
		wall_color = value
		rebuild()
@export var trim_color: Color = Color(0.93, 0.91, 0.86):
	set(value):
		trim_color = value
		rebuild()
@export var baseboard: bool = true:
	set(value):
		baseboard = value
		rebuild()
@export var crown: bool = true:
	set(value):
		crown = value
		rebuild()
# Trim on the back face too (for walls seen from both sides)
@export var both_sides: bool = true:
	set(value):
		both_sides = value
		rebuild()

const BASEBOARD_HEIGHT: float = 0.14
const BASEBOARD_DEPTH: float = 0.025
# Crown is two steps: a deep band at the ceiling and a shallower lip under it
const CROWN_HEIGHT: float = 0.1
const CROWN_DEPTH: float = 0.04
const CROWN_LIP_HEIGHT: float = 0.04
const CROWN_LIP_DEPTH: float = 0.02

const GENERATED_GROUP: StringName = &"_room_wall_generated"

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	if not is_node_ready():
		return
	for child in get_children():
		if child.is_in_group(GENERATED_GROUP):
			remove_child(child)
			child.queue_free()

	var wall_material := flat_material(wall_color)
	var trim_material := flat_material(trim_color)
	add_box("Wall", Vector3(0, size.y / 2, 0), size, wall_material)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y / 2, 0)
	add_generated(shape)

	var sides: Array = [1.0, -1.0] if both_sides else [1.0]
	for side in sides:
		if baseboard:
			add_trim("Baseboard", side, 0.0, BASEBOARD_HEIGHT, BASEBOARD_DEPTH, trim_material)
		if crown:
			add_trim("Crown", side, size.y - CROWN_HEIGHT, CROWN_HEIGHT, CROWN_DEPTH, trim_material)
			add_trim("CrownLip", side, size.y - CROWN_HEIGHT - CROWN_LIP_HEIGHT, CROWN_LIP_HEIGHT, CROWN_LIP_DEPTH, trim_material)

# A strip along the wall's face on `side` (+1 front/+Z, -1 back), from height
# `bottom`, sticking out `depth` from the face
func add_trim(trim_name: String, side: float, bottom: float, height: float, depth: float, material: Material) -> void:
	var z: float = side * (size.z / 2 + depth / 2)
	add_box(trim_name, Vector3(0, bottom + height / 2, z), Vector3(size.x, height, depth), material)

func add_box(box_name: String, position_: Vector3, box_size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var instance := MeshInstance3D.new()
	instance.name = box_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position_
	add_generated(instance)

func add_generated(node: Node) -> void:
	node.add_to_group(GENERATED_GROUP)
	# no owner, so the generated parts are never saved into the scene file
	add_child(node, true)

func flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material
