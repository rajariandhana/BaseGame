@tool
extends TriggerArea
class_name TriggerChangeScene

# A glowing portal. Walking through it calls handle() (see TriggerArea); subclasses decide
# which scene to change to. The visuals and the trigger box are built from the exports below,
# so each placement can be sized to fit (they also preview in the editor).

@export_range(0.6, 4.0, 0.05) var width: float = 2.0:
	set(value):
		width = value
		_rebuild()
@export_range(1.0, 4.0, 0.05) var height: float = 2.4:
	set(value):
		height = value
		_rebuild()
@export var portal_color: Color = Color(0.35, 0.8, 1.0):
	set(value):
		portal_color = value
		_rebuild()

const FRAME_SIZE: float = 0.12        # thickness of the frame posts and lintel
const FRAME_DEPTH: float = 0.2
const TRIGGER_DEPTH: float = 0.4      # how deep the walk-through trigger box is
const FLOOR_GLOW_DEPTH: float = 1.2   # floor light pool, measured across the portal

const PORTAL_SHADER: Shader = preload("res://world/trigger_area/trigger_change_scene/portal.gdshader")
const FLOOR_SHADER: Shader = preload("res://world/trigger_area/trigger_change_scene/portal_floor.gdshader")

var _visual: Node3D
var _light: OmniLight3D

func _ready() -> void:
	_rebuild()

func _process(delta: float) -> void:
	if _light:
		_light.light_energy = 0.8 + 0.15 * sin(Time.get_ticks_msec() * 0.0017)

func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _visual:
		_visual.queue_free()
	_visual = Node3D.new()
	_visual.name = "PortalVisual"
	add_child(_visual)

	var inner_w: float = width - 2.0 * FRAME_SIZE
	var inner_h: float = height - FRAME_SIZE

	# frame: two posts + lintel, dark with a thin glowing inner trim
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.16, 0.17, 0.2)
	frame_mat.roughness = 0.8
	var trim_mat := StandardMaterial3D.new()
	trim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trim_mat.albedo_color = portal_color
	for side in [-1, 1]:
		_box(Vector3(FRAME_SIZE, height, FRAME_DEPTH), Vector3(side * (width - FRAME_SIZE) / 2.0, height / 2.0, 0), frame_mat)
		_box(Vector3(0.02, inner_h, FRAME_DEPTH + 0.01), Vector3(side * (inner_w / 2.0 - 0.01), inner_h / 2.0, 0), trim_mat)
	_box(Vector3(width, FRAME_SIZE, FRAME_DEPTH), Vector3(0, height - FRAME_SIZE / 2.0, 0), frame_mat)
	_box(Vector3(inner_w - 0.04, 0.02, FRAME_DEPTH + 0.01), Vector3(0, inner_h - 0.01, 0), trim_mat)

	# portal surface
	var surface := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(inner_w - 0.04, inner_h - 0.02)
	surface.mesh = quad
	surface.position = Vector3(0, (inner_h - 0.02) / 2.0, 0)
	var surface_mat := ShaderMaterial.new()
	surface_mat.shader = PORTAL_SHADER
	surface_mat.set_shader_parameter("portal_color", portal_color)
	surface_mat.set_shader_parameter("aspect", quad.size.x / quad.size.y)
	surface.material_override = surface_mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(surface)

	# light pool on the floor
	var floor_glow := MeshInstance3D.new()
	var floor_quad := QuadMesh.new()
	floor_quad.size = Vector2(width + 0.6, FLOOR_GLOW_DEPTH)
	floor_quad.orientation = PlaneMesh.FACE_Y
	floor_glow.mesh = floor_quad
	floor_glow.position = Vector3(0, 0.012, 0)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = FLOOR_SHADER
	floor_mat.set_shader_parameter("portal_color", portal_color)
	floor_glow.material_override = floor_mat
	floor_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(floor_glow)

	# glow spilling onto the surroundings
	_light = OmniLight3D.new()
	_light.light_color = portal_color
	_light.omni_range = max(width, height) * 1.2
	_light.position = Vector3(0, height * 0.45, 0)
	_visual.add_child(_light)

	# small cubes drifting up through the portal
	var motes := CPUParticles3D.new()
	var mote_mesh := BoxMesh.new()
	mote_mesh.size = Vector3.ONE * 0.025
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.vertex_color_use_as_albedo = true
	mote_mesh.material = mote_mat
	motes.mesh = mote_mesh
	motes.amount = int(12 * width)
	motes.lifetime = 2.5
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(inner_w / 2.0 - 0.05, 0.05, 0.12)
	motes.direction = Vector3.UP
	motes.spread = 10.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.25
	motes.initial_velocity_max = 0.6
	motes.angular_velocity_min = -90.0
	motes.angular_velocity_max = 90.0
	var fade := Gradient.new()
	fade.set_color(0, Color(portal_color, 0.0))
	fade.set_color(1, Color(portal_color, 0.0))
	fade.add_point(0.2, Color(portal_color, 0.9))
	motes.color_ramp = fade
	motes.position = Vector3(0, 0.05, 0)
	_visual.add_child(motes)

	# walk-through trigger box (runtime only, so saving a level doesn't store it)
	if not Engine.is_editor_hint():
		var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
		if shape_node:
			var box := BoxShape3D.new()
			box.size = Vector3(inner_w, inner_h, TRIGGER_DEPTH)
			shape_node.shape = box
			shape_node.transform = Transform3D(Basis(), Vector3(0, inner_h / 2.0, 0))

func _box(size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = pos
	_visual.add_child(mesh_instance)

func handle(player: Player) -> void:
	pass
