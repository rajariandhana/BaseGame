extends State

var ap: AnimationPlayer;

const PRINTING_TIME: float = 0.5

func enter() -> void:
	# print("DP.State.PrintingState")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# strip_edges: inline tags like [next=0] leave a trailing space behind
	parent.dialogue_slot.text = parent.current_line.text.strip_edges()
	parent.dialogue_slot.lines_skipped = 0
	if parent.animation_player:
		ap = parent.animation_player
		ap.play("talking")
	await Utils.timeout(PRINTING_TIME)
	parent.wait()

func exit() -> void:
	if ap:
		if ap.is_playing():
			ap.stop()
		ap.play("RESET")
	
	ap = null
