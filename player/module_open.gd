extends State

@export var moveable_state: State

func enter() -> void:
	super()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func exit() -> void:
	parent.module_host.close()

func process_input(event: InputEvent) -> State:
	if event.is_action_pressed("ui_cancel"):
		return moveable_state
	return null
