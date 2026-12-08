extends TriggerArea

# Along the far wall of the lab behind the locked door: walking up to it with the
# recruitment file passes the test and shows a "test passed" card, then the game
# goes back to the main menu. Without the file the player is told to go back for it.

const END_WAIT: float = 4.0
const TOAST_TIME: float = 2.5

var finished: bool = false
var toast: Label

func handle(player: Player) -> void:
	if finished:
		return
	if not GameManager.found_files:
		show_toast("You haven't found your recruitment file yet.")
		return
	finished = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	show_end_card()
	await get_tree().create_timer(END_WAIT).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameManager.change_scene(Scenes.main_menu_scene)

func show_end_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.051, 0.047, 0.043, 0.92)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(centre)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 16)
	centre.add_child(lines)
	for line: Array in [["TEST PASSED", &"HeaderLabel"], ["You escaped with your recruitment file.", &""], ["We'll be in touch.", &"CaptionLabel"]]:
		var label := Label.new()
		label.text = line[0]
		label.theme_type_variation = line[1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# light text on the dark card
		label.add_theme_color_override("font_color", Color(0.925, 0.898, 0.835))
		lines.add_child(label)
	shade.modulate.a = 0.0
	centre.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(shade, "modulate:a", 1.0, 0.6)
	tween.tween_property(centre, "modulate:a", 1.0, 0.6).set_delay(0.3)

func show_toast(text: String) -> void:
	AudioManager.play_sfx(preload("res://audio/sfx/ui/deny.wav"))
	if toast == null:
		var layer := CanvasLayer.new()
		add_child(layer)
		toast = Label.new()
		toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
		toast.position.y -= 160
		toast.add_theme_color_override("font_color", Color(0.925, 0.898, 0.835))
		toast.add_theme_color_override("font_outline_color", Color(0.051, 0.047, 0.043))
		toast.add_theme_constant_override("outline_size", 12)
		layer.add_child(toast)
	toast.text = text
	toast.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(TOAST_TIME)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5)
