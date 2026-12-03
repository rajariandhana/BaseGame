extends State

func enter() -> void:
	# print("DP.State.WaitNext")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	parent.next_key.visible = true

func exit() -> void:
	parent.next_key.visible = false

func process_physics(_delta: float) -> State:
	if Utils.action_pressed([Inputs.Keys.E]):
		if parent.has_more_pages():
			parent.next_page()
		else:
			parent.advance()
	return null
