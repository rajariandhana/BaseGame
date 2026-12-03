extends Item

# While equipped, [LMB] toggles every TV in the "tv" group
func use_primary() -> void:
	toggle_tv()

func use_primary_on_object(target: Interactable) -> void:
	toggle_tv()

func toggle_tv() -> void:
	get_tree().call_group("tv", "toggle_power")
