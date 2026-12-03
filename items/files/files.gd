extends Item

# The player's recruitment file: a manila folder. Picking it up or equipping it counts
# as finding it (see `taken`), even before it reaches the inventory.

signal taken

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.PICKUP or action == Inputs.Keys.EQUIP:
		taken.emit()
	super(action, body)
