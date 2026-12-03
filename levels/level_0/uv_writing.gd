extends MeshInstance3D

# Writing in UV ink (here, the green triangle's number on the ceiling). It only shows inside the
# beam of a UV flashlight (a node in the "uv_light" group) while `lamp` is off.

@export var lamp: CeilingLight

var material: ShaderMaterial

func _ready() -> void:
	material = mesh.surface_get_material(0)

func _process(_delta: float) -> void:
	var torch: UVFlashlight = find_torch()
	var dark: bool = lamp == null or not lamp.is_on
	if torch == null or not dark:
		material.set_shader_parameter("strength", 0.0)
		return
	var beam: SpotLight3D = torch.beam
	material.set_shader_parameter("strength", 1.0)
	material.set_shader_parameter("light_pos", beam.global_position)
	material.set_shader_parameter("light_dir", -beam.global_basis.z)
	material.set_shader_parameter("cone_cos", torch.cone_cos())
	material.set_shader_parameter("light_range", beam.spot_range)

# A UV flashlight that's in the world and switched on (one in the inventory is out
# of the tree, so it doesn't count)
func find_torch() -> UVFlashlight:
	for node: Node in get_tree().get_nodes_in_group("uv_light"):
		if node is UVFlashlight and node.is_inside_tree() and node.is_on:
			return node
	return null
