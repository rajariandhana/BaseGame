extends CanvasLayer
class_name Inventory

# requires only contain <= 1 child
@onready var equipped_slots: VBoxContainer = $CenterContainer/MarginContainer/VBoxContainer/Equipped/VBoxContainer/EquippedSlots
@onready var storage: Storage = $CenterContainer/MarginContainer/VBoxContainer/Storage

@onready var item_slot_scene: PackedScene = preload("res://storage/item_slot.tscn")
var equipped_slot: ItemSlot
var equipped_data: ItemData
# The held item's own name (e.g. "Desk Key"), which can differ from its ItemData's
var equipped_label: String
# Stowed item nodes, kept out of the scene tree so per-instance state
# (e.g. a key's door_id) survives being put away. slot ID -> Item
var stowed: Dictionary[int, Item] = {}

signal request_drop_equipped()

func _ready() -> void:
	storage.open()
	close()

func open() -> void:
	visible = true

func close() -> void:
	visible = false

# Returns the storage slot ID, or -1 when the storage is full. `label` is the
# picked-up item's own name; empty uses the ItemData's display_name.
func pickup(item_data: ItemData, label: String = "") -> int:
	return storage.insert(item_data, label)

# Moves the equipped item's data into storage. Returns its slot ID, or -1 if it couldn't
func unequip() -> int:
	if equipped_slot == null or equipped_data == null:
		return -1
	var slot_ID: int = pickup(equipped_data, equipped_label)
	if slot_ID == -1:
		return -1
	remove_equipped()
	return slot_ID

func stow(slot_ID: int, item: Item) -> void:
	stowed[slot_ID] = item

# Returns the stowed node for the slot (or null) and forgets it
func take_stowed(slot_ID: int) -> Item:
	var item: Item = stowed.get(slot_ID)
	stowed.erase(slot_ID)
	return item

func _exit_tree() -> void:
	# stowed nodes aren't in the tree, so nothing else frees them
	for item: Item in stowed.values():
		if is_instance_valid(item):
			item.free()
	stowed.clear()

func equip(item_data: ItemData, label: String = ""):
	equipped_data = item_data
	equipped_label = label
	equipped_slot = item_slot_scene.instantiate()
	equipped_slots.add_child(equipped_slot)
	equipped_slot.fill(0, item_data, label)
	equipped_slot.connect_actions(null, on_drop_equipped, on_unequip)
	equipped_slot.can_equip = false

func drop_equipped():
	equipped_slot.queue_free()

func drop(item_data: ItemData):
	#print("DROP ", item_data.display_name)
	request_drop_equipped.emit()

func remove_equipped():
	equipped_data = null
	equipped_slot.queue_free()

func remove_from_storage(slot_ID: int):
	storage.remove(slot_ID)

var on_drop_equipped: Callable
var on_unequip: Callable
var on_equip_storage: Callable
var on_drop_storage: Callable

func bind_functions(on_drop_equipped: Callable, on_equip_storage: Callable, on_drop_storage: Callable, on_unequip: Callable = Callable()):
	self.on_drop_equipped = on_drop_equipped
	self.on_unequip = on_unequip
	self.on_equip_storage = on_equip_storage
	self.on_drop_storage = on_drop_storage
	storage.bind_functions(on_equip_storage, on_drop_storage)
