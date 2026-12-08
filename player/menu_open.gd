extends State

@export var moveable_state: State

const OPEN_SOUND: AudioStream = preload("res://audio/sfx/ui/open_panel.wav")
const CLOSE_SOUND: AudioStream = preload("res://audio/sfx/ui/close_panel.wav")

func enter() -> void:
  super()
  parent.menu.open()
  AudioManager.play_sfx(OPEN_SOUND)
  AudioManager.set_muffled(true)
  Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func exit() -> void:
  parent.menu.close()
  AudioManager.play_sfx(CLOSE_SOUND)
  AudioManager.set_muffled(false)

func process_input(event: InputEvent) -> State:
  if event.is_action_pressed("ui_cancel"):
    return moveable_state
  return null