extends VBoxContainer
class_name AudioSettings

# Volume sliders for AudioManager's adjustable buses (Music and
# SFX), the Audio tab of the pause menu. Each slider has five steps, 0 to 100%;
# 0 is how a bus is muted. Changes apply while dragging and are saved when the
# slider is let go. Releasing the SFX slider plays a click so the
# player hears the new level.

const LABEL_WIDTH: float = 200.0
const SLIDER_WIDTH: float = 360.0

func _ready() -> void:
	add_theme_constant_override("separation", 24)
	for bus: StringName in AudioManager.ADJUSTABLE:
		add_row(bus)

func add_row(bus: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)

	var label := Label.new()
	label.text = String(bus)
	label.custom_minimum_size.x = LABEL_WIDTH
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = AudioManager.VOLUME_STEP
	slider.tick_count = roundi(1.0 / AudioManager.VOLUME_STEP) + 1
	slider.ticks_on_borders = true
	slider.value = AudioManager.get_volume(bus)
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void: AudioManager.set_volume(bus, value))
	slider.drag_ended.connect(func(_changed: bool) -> void:
		AudioManager.save_settings()
		if bus == &"SFX":
			AudioManager.play_sfx(AudioManager.UI_CLICK))
	row.add_child(slider)

