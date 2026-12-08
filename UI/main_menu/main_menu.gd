extends CanvasLayer

const MUSIC: AudioStream = preload("res://audio/music/main_menu.ogg")

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE);
	AudioManager.play_music(MUSIC)

func _on_button_room_0_pressed() -> void:
	GameManager.change_scene(Scenes.room_0_scene)

func _on_button_doors_pressed() -> void:
	GameManager.change_scene(Scenes.doors_scene)

func _on_button_level_0_pressed() -> void:
	GameManager.change_scene(Scenes.level_0_scene)

func _on_button_apartment_unit_pressed() -> void:
	GameManager.change_scene(Scenes.apartment_unit_scene)

func _on_button_item_showcase_pressed() -> void:
	GameManager.change_scene(Scenes.item_showcase_scene)
