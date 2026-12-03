extends ModulePanel3D

# The balance scale up close: the scale, a column of the items on its right pan
# (click to take back) and a column of what the player carries (click to put on
# the pan; items without a weight are greyed out), with the counterweight's
# weight and the total on the pan below the scale. Once the pan balances, the
# lists lock; when the beam has finished settling level the scale is solved and
# the panel closes close_delay seconds later.

@onready var model: BalanceModel = %Model
@onready var carried_list: VBoxContainer = %Carried
@onready var pan_list: VBoxContainer = %OnPan
@onready var close_button: Button = %Close
@onready var counterweight_label: Label = %CounterweightLabel
@onready var total_label: Label = %TotalLabel

var scale_module: BalanceScale
var player: Player

func _setup_panel() -> void:
	scale_module = module
	player = GameManager.get_player()
	close_button.pressed.connect(request_close)
	refresh()
	# balanced but not solved yet: closed during the settling last time
	if scale_module.is_balanced() and not scale_module.is_solved:
		settle()

func _process(_delta: float) -> void:
	if scale_module:
		model.tilt = scale_module.model.tilt

func refresh() -> void:
	for child: Node in carried_list.get_children() + pan_list.get_children():
		child.queue_free()
	# what the player carries: the held item, then the inventory
	var held: Item = player.get_equipped()
	if held:
		add_carried(ItemDB.get_item(held.item_ID), held.display_name, func() -> void: put_held())
	for slot_ID: int in player.inventory.storage.items:
		var slot: ItemSlot = player.inventory.storage.items[slot_ID]
		add_carried(slot.item_data, slot.label, func() -> void: put_stored(slot_ID))
	for i in scale_module.on_pan.size():
		pan_list.add_child(button(scale_module.on_pan[i].display_name, func() -> void: take_back(i)))
	show_load()
	counterweight_label.text = "Weight: %d g" % roundi(scale_module.counterweight)
	total_label.text = "Total: %d g" % roundi(scale_module.load_weight())
	if scale_module.is_locked():
		for entry: Node in carried_list.get_children() + pan_list.get_children():
			if entry is Button:
				entry.disabled = true

func add_carried(data: ItemData, label: String, on_press: Callable) -> void:
	var entry: Button = button(label, on_press)
	if data.weight <= 0.0:
		entry.disabled = true
		entry.tooltip_text = label + " won't sit on the scale."
	carried_list.add_child(entry)

func button(text: String, on_press: Callable) -> Button:
	var entry := Button.new()
	entry.text = text
	# the columns keep a fixed width: long names are cut with "…" instead of
	# widening the column (and shifting everything) as items move around
	entry.clip_text = true
	entry.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	entry.tooltip_text = text
	entry.pressed.connect(on_press)
	return entry

func put_held() -> void:
	var item: Item = player.get_equipped()
	if item == null or scale_module.is_locked():
		return
	player.inventory.remove_equipped()
	put(item)

func put_stored(slot_ID: int) -> void:
	if scale_module.is_locked() or not player.inventory.storage.items.has(slot_ID):
		return
	var item: Item = player.inventory.take_stowed(slot_ID)
	if item == null:
		item = player.inventory.storage.items[slot_ID].item_data.scene.instantiate()
	player.inventory.remove_from_storage(slot_ID)
	put(item)

func put(item: Item) -> void:
	if item.get_parent():
		item.get_parent().remove_child(item)
	scale_module.put(item)
	refresh()
	if scale_module.is_balanced():
		settle()

# Solves the scale once the beam has stopped moving (complete() starts the
# host's close timer)
func settle() -> void:
	if scale_module.is_tilting():
		scale_module.tilt_tween.finished.connect(complete, CONNECT_ONE_SHOT)
	else:
		complete()

func take_back(index: int) -> void:
	if scale_module.is_locked():
		return
	var item: Item = scale_module.take(index)
	var slot_ID: int = player.inventory.pickup(ItemDB.get_item(item.item_ID), item.display_name)
	if slot_ID == -1:
		# no room: it stays on the pan
		scale_module.put(item)
		return
	player.inventory.stow(slot_ID, item)
	refresh()

# Copies of the items' meshes on this model's pan (the items stay on the real scale)
func show_load() -> void:
	var copies: Array = []
	for item: Item in scale_module.on_pan:
		var copy := Node3D.new()
		for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
			var part := MeshInstance3D.new()
			part.mesh = mesh.mesh
			part.material_override = mesh.material_override
			part.transform = item.global_transform.affine_inverse() * mesh.global_transform if item.is_inside_tree() else mesh.transform
			copy.add_child(part)
		if flat_shading:
			LowPoly.flatten(copy)
		copies.append(copy)
	for old: Node in model.load_root.get_children():
		old.queue_free()
	model.show_load(copies)
