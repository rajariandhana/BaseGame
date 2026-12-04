extends Control
class_name ItemSlot

# One item in the inventory: its icon and name. Right-click for a menu: Equip and
# Drop for stored items, Unequip (back to storage) and Drop for the equipped one.

signal request_equip(slot_ID: int, item_data: ItemData)
signal request_drop(slot_ID: int, item_data: ItemData)
signal request_unequip(slot_ID: int, item_data: ItemData)

enum Action { EQUIP, DROP, UNEQUIP }

var slot_ID: int
var item_data: ItemData
# The item's own name (e.g. "Desk Key"), shown instead of the ItemData's when set
var label: String
# Off for the equipped slot: the menu offers Unequip instead of Equip
var can_equip: bool = true

@onready var icon: TextureRect = $MarginContainer/HBoxContainer/Icon
@onready var item_name: Label = $MarginContainer/HBoxContainer/Name

var menu: PopupMenu

func _ready() -> void:
	menu = PopupMenu.new()
	# same size as the item names, with room around each option
	menu.add_theme_font_size_override("font_size", 48)
	menu.add_theme_constant_override("v_separation", 14)
	menu.add_theme_constant_override("item_start_padding", 20)
	menu.add_theme_constant_override("item_end_padding", 28)
	add_child(menu)
	menu.id_pressed.connect(_on_menu_id_pressed)
	mouse_entered.connect(func() -> void: self_modulate = Color(0.85, 0.82, 0.75))
	mouse_exited.connect(func() -> void: self_modulate = Color.WHITE)

func fill(in_slot_ID: int, in_item_data: ItemData, in_label: String = "") -> void:
	slot_ID = in_slot_ID
	item_data = in_item_data
	label = in_label if in_label != "" else in_item_data.display_name
	item_name.text = label
	icon.texture = item_data.icon

func connect_actions(on_equip, on_drop, on_unequip = null) -> void:
	if on_unequip and not request_unequip.is_connected(on_unequip):
		request_unequip.connect(on_unequip)
	if on_equip and not request_equip.is_connected(on_equip):
		request_equip.connect(on_equip)
	if on_drop and not request_drop.is_connected(on_drop):
		request_drop.connect(on_drop)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		open_menu(event.position)
		accept_event()

# `at` is where the slot was clicked, in the slot's own coordinates
func open_menu(at: Vector2) -> void:
	menu.clear()
	if can_equip:
		menu.add_item("Equip", Action.EQUIP)
	else:
		menu.add_item("Unequip", Action.UNEQUIP)
	menu.add_item("Drop", Action.DROP)
	menu.reset_size()
	# popups are placed in screen space, so go through the slot's screen transform
	menu.popup(Rect2i(Vector2i(get_screen_transform() * at), Vector2i.ZERO))

func _on_menu_id_pressed(id: int) -> void:
	match id:
		Action.EQUIP:
			request_equip.emit(slot_ID, item_data)
		Action.DROP:
			request_drop.emit(slot_ID, item_data)
		Action.UNEQUIP:
			request_unequip.emit(slot_ID, item_data)
