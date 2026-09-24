extends CharacterBody3D
class_name Player

const RAY_LENGTH: float = 1000.0

@onready var camera_3d: Camera3D = %Camera3D
@onready var ray_cast_3d: RayCast3D = $Camera3D/RayCast3D
@onready var space_state = get_world_3d().direct_space_state

@onready var interact_ray: RayCast3D = $Camera3D/InteractRay
@onready var hover_message: Label = $HUD/HoverMessage
@onready var cross_hair: Label = $HUD/CrossHair

@onready var hand: Node3D = $Camera3D/Hand

@onready var state_machine: StateMachine = $StateMachine
@export var moveable: State
@onready var inventory: Inventory = $Inventory
@onready var dialogue_panel: CanvasLayer = $DialoguePanel
@onready var menu: CanvasLayer = $Menu

# Mouse look smoothing: higher = snappier, 0 = raw input
@export_range(0.0, 60.0) var look_smoothing: float = 30.0

const PITCH_LIMIT: float = deg_to_rad(60.0)

# The camera is placed every rendered frame (not every physics tick) at the body's
# interpolated position, so movement and mouse look stay smooth at any refresh rate.
var camera_offset: Vector3
var target_yaw: float
var target_pitch: float
var yaw: float
var pitch: float

func _ready() -> void:
	#return
	camera_offset = camera_3d.position
	target_yaw = rotation.y
	target_pitch = camera_3d.rotation.x
	yaw = target_yaw
	pitch = target_pitch
	camera_3d.top_level = true
	camera_3d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	update_camera()
	GameManager.set_player(self)
	if not inventory.request_drop_equipped.is_connected(drop_item_to_world):
		inventory.request_drop_equipped.connect(drop_item_to_world)
	inventory.bind_functions(drop_equipped, equip_from_storage, drop_from_storage)
	state_machine.init(self)

func _unhandled_input(event: InputEvent) -> void:
	state_machine.process_input(event)

func _process(delta: float) -> void:
	if look_smoothing > 0.0:
		var weight: float = 1.0 - exp(-look_smoothing * delta)
		yaw = lerp_angle(yaw, target_yaw, weight)
		pitch = lerp(pitch, target_pitch, weight)
	else:
		yaw = target_yaw
		pitch = target_pitch
	update_camera()

# Mouse deltas in radians
func add_look(delta_yaw: float, delta_pitch: float) -> void:
	target_yaw += delta_yaw
	target_pitch = clamp(target_pitch + delta_pitch, -PITCH_LIMIT, PITCH_LIMIT)

func update_camera() -> void:
	var origin: Vector3 = get_global_transform_interpolated().origin
	camera_3d.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), origin + camera_offset)

func handle_equipped() -> void:
	var item: Item = get_equipped()
	if item == null:
		return
	var target = interact_ray.get_collider()
	if Utils.action_pressed([Inputs.Keys.DROP]):
		drop_equipped(0, null)
	elif Utils.action_pressed([Inputs.Keys.USE_PRIMARY]):
		item.use(Inputs.Keys.USE_PRIMARY, target)
	elif Utils.action_pressed([Inputs.Keys.USE_SECONDARY]):
		item.use(Inputs.Keys.USE_SECONDARY, target)

# func _process(delta: float) -> void:
# 	state_machine.process_frame(delta)

func _physics_process(delta: float) -> void:
	state_machine.process_physics(delta)

func equip(item: Item):
	if is_equipped():
		inventory.unequip()
		set_hand(null)
	var item_data: ItemData = ItemDB.get_item(item.item_ID)
	inventory.equip(item_data)
	set_hand(item)

func set_hand(item: Item):
	if item == null:
		var equipped: Item = get_equipped()
		equipped.queue_free()
		return
	set_item(item, true)
	item.reparent(hand)
	item.transform = Transform3D.IDENTITY
	#item.position = Vector3.ZERO
	#print("set to ", item.equip_rotation)
	#item.rotation_degrees = item.equip_rotation

func set_item(item: Node3D, status: bool):
	if item is RigidBody3D:
		item.freeze = status
	var shape:= item.get_node_or_null("CollisionShape3D")
	if shape:
		shape.disabled = status

func pickup(item: Item):
	var item_data: ItemData = ItemDB.get_item(item.item_ID)
	inventory.pickup(item_data)
	item.queue_free()

func drop_equipped(slot_ID: int, item_data: ItemData):
	var equipped: Item = get_equipped()
	if !is_equipped():
		return
	inventory.remove_equipped()
	drop_item_to_world(equipped)
	inventory.drop_equipped()

func drop_item_to_world(item: Item):
	#print("drop_item_to_world")
	#if !is_equipped():
		#return
	item.reparent(get_parent())
	item.global_position = hand.global_position
	item.rotation_degrees.x = -45
	item.reset_physics_interpolation()
	set_item(item, false)

func is_equipped() -> bool:
	if hand.get_child_count() == 0:
		return false
	return true

# requires hand not empty
func get_equipped() -> Item:
	var item := hand.get_child(0)
	if item is Item:
		return item
	return null

func equip_from_storage(slot_ID: int, item_data: ItemData):
	#print("equip_from_storage ", item_data.display_name)
	var item: Item = item_data.scene.instantiate()
	add_child(item)
	equip(item)
	inventory.remove_from_storage(slot_ID)

func drop_from_storage(slot_ID: int, item_data: ItemData):
	#print("drop_from_storage ", item_data.display_name)
	var item: Item = item_data.scene.instantiate()
	add_child(item)
	drop_item_to_world(item)
	inventory.remove_from_storage(slot_ID)
