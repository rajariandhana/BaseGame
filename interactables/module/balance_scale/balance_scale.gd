extends Module
class_name BalanceScale

# A two-pan balance. The left pan holds a fixed counterweight; the player puts
# items with a weight (ItemData.weight) from their inventory on the right pan, in
# the panel. When both sides weigh the same the beam levels, the scale is solved
# and a little drawer pops out of the base.
# Items on the pan are kept here (frozen, not collidable) and shown on the pan.

@export var counterweight: float = 900.0
# How far the beam tips at most, when one side is far heavier
const MAX_TILT: float = deg_to_rad(14.0)
const TILT_TIME: float = 0.5
const DRAWER_OUT: float = 0.14
const DRAWER_TIME: float = 0.4

@onready var model: BalanceModel = $Model
@onready var drawer: Node3D = $Drawer

var on_pan: Array[Item] = []
var tilt_tween: Tween

func _ready_module() -> void:
	model.tilt = target_tilt()

static func weight_of(item: Item) -> float:
	var data: ItemData = ItemDB.get_item(item.item_ID)
	return data.weight if data else 0.0

func load_weight() -> float:
	var total: float = 0.0
	for item: Item in on_pan:
		total += weight_of(item)
	return total

func is_balanced() -> bool:
	return absf(load_weight() - counterweight) < 0.5

# Balanced (or solved): nothing more can be put on or taken off
func is_locked() -> bool:
	return is_solved or is_balanced()

# True while the beam is still moving to its new tilt
func is_tilting() -> bool:
	return tilt_tween != null and tilt_tween.is_running()

# Positive: the player's side is heavier and tips down
func target_tilt() -> float:
	var difference: float = (load_weight() - counterweight) / counterweight
	return clampf(difference * 1.5, -1.0, 1.0) * MAX_TILT

# `item` must already be out of the player's hands and inventory
func put(item: Item) -> void:
	GameManager.get_player().set_item(item, true)
	on_pan.append(item)
	refresh()

# Takes the item at `index` off the pan and returns it (out of the tree)
func take(index: int) -> Item:
	var item: Item = on_pan[index]
	on_pan.remove_at(index)
	item.get_parent().remove_child(item)
	refresh()
	return item

func refresh() -> void:
	model.show_load(on_pan)
	if tilt_tween:
		tilt_tween.kill()
	tilt_tween = create_tween()
	tilt_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tilt_tween.tween_property(model, "tilt", target_tilt(), TILT_TIME)

# The panel solves it once the beam has settled level, so the drawer comes out after
func _on_solved() -> void:
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(drawer, "position:z", drawer.position.z + DRAWER_OUT, DRAWER_TIME)
