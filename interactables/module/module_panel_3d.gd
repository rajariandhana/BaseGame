extends ModulePanel
class_name ModulePanel3D

# A ModulePanel whose mini-game is a small 3D scene of its own (own camera and
# lights, separate from the level). The panel is still a Control, so the
# ModuleHost, Module and ModuleOpen state treat 2D and 3D modules the same.
#
# Scene layout: any Controls (title, buttons...) plus a SubViewportContainer
# (stretch on) holding a SubViewport with the 3D content and a Camera3D.
# Set `viewport` to that SubViewport. Clicks on CollisionObject3D nodes inside it
# can be handled with on_click().

@export var viewport: SubViewport
# Low-poly look: give every face one flat normal (see LowPoly)
@export var flat_shading: bool = true

# Runs before _setup_panel(), so children can call on_click() there
func setup(in_module: Module) -> void:
	if viewport:
		viewport.own_world_3d = true
		viewport.physics_object_picking = true
	super(in_module)
	if viewport and flat_shading:
		LowPoly.flatten(viewport)

# Calls callback(body) when the player left-clicks body inside the viewport
func on_click(body: CollisionObject3D, callback: Callable) -> void:
	body.input_ray_pickable = true
	body.input_event.connect(func(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape: int) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call(body)
	)
