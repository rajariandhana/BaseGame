extends Node3D
class_name BalanceModel

# The look of a two-pan balance: a beam on a pillar, a pan hanging from each end
# (the pans stay level as the beam tips). The left pan holds the fixed
# counterweight; things put on the scale sit on the right pan.
# Used by the scale in the room and by its panel.

@onready var beam: Node3D = $Beam
@onready var pan_left: Node3D = $Beam/PanLeft
@onready var pan_right: Node3D = $Beam/PanRight
@onready var load_root: Node3D = $Beam/PanRight/Load

# Where things sit on the right pan, by how many there are
const SPOTS: Array[Vector3] = [Vector3(-0.045, 0, -0.03), Vector3(0.045, 0, 0.03), Vector3(0.045, 0, -0.035), Vector3(-0.045, 0, 0.035), Vector3(0, 0, 0)]

# Radians; positive tips the right pan down
var tilt: float = 0.0:
	set(value):
		tilt = value
		if is_node_ready():
			beam.rotation.z = -tilt
			pan_left.rotation.z = tilt
			pan_right.rotation.z = tilt

func _ready() -> void:
	tilt = tilt

# Shows `nodes` on the right pan (the caller owns them: they are only reparented)
func show_load(nodes: Array) -> void:
	for child: Node in load_root.get_children():
		load_root.remove_child(child)
	for i in nodes.size():
		var node: Node3D = nodes[i]
		if node.get_parent():
			node.get_parent().remove_child(node)
		load_root.add_child(node)
		node.transform = Transform3D(Basis(), SPOTS[i] if nodes.size() > 1 else Vector3.ZERO)
		if i >= SPOTS.size():
			node.position = SPOTS[-1]
