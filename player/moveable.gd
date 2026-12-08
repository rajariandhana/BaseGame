extends State

@export var inventory_open_state: State
@export var talking_state: State
@export var menu_open_state: State

const SPEED: float = 5.5 # 5.5 meter/second
# How quickly the player reaches / loses full speed (higher = snappier)
const ACCELERATION: float = 12.0
const DECELERATION: float = 14.0
const AIR_CONTROL: float = 0.3

const MOUSE_SPEED_X: float = 0.2
const MOUSE_SPEED_Y: float = 0.3

func enter() -> void:
	super()
	parent.cross_hair.visible = true
	parent.hover_message.text = ""
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	# does that mean enter is enable movement keys

func exit() -> void:
	parent.cross_hair.visible = false
	parent.interact_ray.clear_hover()
	
func process_physics(delta: float) -> State:

	if Utils.action_pressed([Inputs.Keys.OPEN_INVENTORY]):
		return inventory_open_state
	handle_move(delta)
	return parent.interact_ray.scan()

func handle_move(delta: float) -> void:
	var input_direction_2D: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)
	var input_direction_3D: Vector3 = Vector3(
		input_direction_2D.x,
		0.0,
		input_direction_2D.y
	)
	# the body faces where the (smoothed) camera looks
	parent.rotation.y = parent.yaw
	var direction: Vector3 = parent.transform.basis * input_direction_3D
	var rate: float = ACCELERATION if direction.length_squared() > 0.0 else DECELERATION
	if not parent.is_on_floor():
		rate *= AIR_CONTROL
	var weight: float = 1.0 - exp(-rate * delta)
	parent.velocity.x = lerp(parent.velocity.x, direction.x * SPEED, weight)
	parent.velocity.z = lerp(parent.velocity.z, direction.z * SPEED, weight)

	parent.velocity.y -= 20.0 * delta
	if Input.is_action_just_pressed("jump") and parent.is_on_floor():
		parent.velocity.y = 10.0
	elif Input.is_action_just_released("jump") and parent.velocity.y > 0.0:
		parent.velocity.y = 0

	parent.move_and_slide()
	parent.update_footsteps(delta)

func process_input(event: InputEvent) -> State:
	if event.is_action_pressed("ui_cancel"):
		return menu_open_state
		# go to pause menu, should it be a state or not?
		# cause pause should affect everything to pause, not just the player
	elif event is InputEventMouseMotion:
		handle_mouse_direction(event)
	return null

func handle_mouse_direction(event: InputEventMouseMotion) -> void:
	parent.add_look(
		deg_to_rad(-event.relative.x * MOUSE_SPEED_Y),
		deg_to_rad(-event.relative.y * MOUSE_SPEED_X)
	)
