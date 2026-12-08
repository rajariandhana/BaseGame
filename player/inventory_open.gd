extends State

@export var moveable_state: State

const OPEN_SOUND: AudioStream = preload("res://audio/sfx/ui/open_panel.wav")
const CLOSE_SOUND: AudioStream = preload("res://audio/sfx/ui/close_panel.wav")

func enter() -> void:
  super()
  parent.inventory.open()
  AudioManager.play_sfx(OPEN_SOUND)
  Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func exit() -> void:
  parent.inventory.close()
  AudioManager.play_sfx(CLOSE_SOUND)
  # disable movement keys?

func process_physics(_delta: float) -> State:
  if Utils.action_pressed([Inputs.Keys.OPEN_INVENTORY]):
    return moveable_state
  return null