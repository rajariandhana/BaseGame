extends "res://interactables/module/combination_lock/combination_lock_panel.gd"

# The vault's lock: the combination lock's three dials, each under a colour-coded
# symbol (red circle, green triangle, blue square). The number for each symbol is
# hidden somewhere in the room; the vault's `code` lists them in that order.

func _setup_panel() -> void:
	super()
	status.text = "Click a dial to turn it"
