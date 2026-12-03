extends Interactable
class_name Item

@export var item_ID: String

signal request_equip(item: Node3D)
signal request_pickup(item: Node3D)

# Makes it only set on layer 3
const ITEM_DEFAULT_COLLISION_LAYER := 1 << (3 - 1)

# How the item sits in the player's hand (applied to the hand's Grip node, so the item's
# own transform and animations stay untouched; scaling here is safe for physics bodies)
@export_group("Hold")
@export var hold_position: Vector3 = Vector3.ZERO
@export var hold_rotation_degrees: Vector3 = Vector3.ZERO
@export_range(0.05, 4.0, 0.01) var hold_scale: float = 1.0

# Resting orientation when dropped or placed (the player's facing is applied on top)
@export_group("Drop")
@export var drop_rotation_degrees: Vector3 = Vector3.ZERO
# When aiming at a surface within reach, set the item down on it instead of tossing it
@export var placeable: bool = true
@export_group("")

func get_hold_transform() -> Transform3D:
	var hold_basis := Basis.from_euler(hold_rotation_degrees * PI / 180.0).scaled(Vector3.ONE * hold_scale)
	return Transform3D(hold_basis, hold_position)

var is_equipped: bool = false

# child must not use built in _init() and or _ready()
# use _init_item() _ready_item() instead
func _init_interactable() -> void:
	interactions[Inputs.Keys.EQUIP] = "Equip"
	interactions[Inputs.Keys.PICKUP] = "Pickup"
	#interactions[Inputs.Keys.USE_PRIMARY] = "Use Primary"
	collision_layer = ITEM_DEFAULT_COLLISION_LAYER
	# A dropped item can fall fast enough to step right past a thin floor in one
	# physics frame (CSG floors collide as a single surface), so check continuously
	var body: Object = self
	if body is RigidBody3D:
		body.continuous_cd = true
	_init_item()
func _ready_interactable() -> void:
	var data: ItemData = ItemDB.get_item(item_ID)
	if display_name == null or display_name.is_empty():
		display_name = data.display_name
	_ready_item()
func _init_item() -> void:
	pass
func _ready_item() -> void:
	pass

func interact(action: Inputs.Keys, body: Node) -> void:
	match action:
		Inputs.Keys.EQUIP:
			#print("Equip ", display_name)
			request_equip.emit(self)
		Inputs.Keys.PICKUP:
			#print("Pickup ", display_name)
			request_pickup.emit(self)
		#Inputs.Keys.USE_PRIMARY:
			#print("Use Primary ", display_name)

func use(key: Inputs.Keys, target: Node):
	match key:
		Inputs.Keys.USE_PRIMARY:
			if target is Interactable:
				use_primary_on_object(target)
			else:
				use_primary()
		Inputs.Keys.USE_SECONDARY:
			if target is Interactable:
				use_secondary_on_object(target)
			else:
				use_secondary()

func equip():
	is_equipped = true

# filled with pass so child can override
func use_primary_on_object(target: Interactable):
	print(display_name, ": use_primary on ", target.display_name)

func use_primary():
	print(display_name, ": use_primary")

func use_secondary_on_object(target: Interactable):
	print(display_name, ": use_secondary on ", target.display_name)

func use_secondary():
	print(display_name, ": use_secondary")
