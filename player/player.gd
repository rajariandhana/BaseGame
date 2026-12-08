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
@onready var grip: Node3D = $Camera3D/Hand/Grip

@onready var state_machine: StateMachine = $StateMachine
@export var moveable: State
@onready var inventory: Inventory = $Inventory
@onready var dialogue_panel: CanvasLayer = $DialoguePanel
@onready var menu: CanvasLayer = $Menu
@onready var module_host: ModuleHost = $ModuleHost

# Mouse look smoothing: higher = snappier, 0 = raw input
@export_range(0.0, 60.0) var look_smoothing: float = 30.0

const PITCH_LIMIT: float = deg_to_rad(85.0)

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
	inventory.bind_functions(drop_equipped, equip_from_storage, drop_from_storage, unequip_to_storage)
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

# ---------------------------------------------------------------------------
# Items: equip / stow / pick up / drop
#
# The held item lives under Hand/Grip. The Grip carries the item's hold pose
# (Item.hold_position/rotation/scale); the item itself keeps an identity transform,
# so its own animations still work and physics bodies are never scaled.

const PICKUP_SOUND: AudioStream = preload("res://audio/sfx/world/pickup.wav")
const IMPACT_SOUND: SoundData = preload("res://audio/sfx/world/impact_soft.tres")

const DROP_REACH: float = 2.0          # how far away an item can be placed on a surface
const DROP_FORWARD: float = 0.6        # where an item is tossed when not aiming at anything
const DROP_TOSS_SPEED: float = 1.5     # forward speed given to a tossed item
const PLACE_GAP: float = 0.01          # gap left between a placed item and the surface

func equip(item: Item):
	if is_equipped():
		stow_equipped()
	var item_data: ItemData = ItemDB.get_item(item.item_ID)
	inventory.equip(item_data, item.display_name)
	AudioManager.play_sfx(PICKUP_SOUND, null, &"World")
	set_hand(item)

# Puts the held item into storage (keeping its node). If storage is full it's
# dropped, or with `drop_if_full` off it stays in hand.
func stow_equipped(drop_if_full: bool = true) -> void:
	var held: Item = get_equipped()
	if held == null:
		return
	var slot_ID: int = inventory.unequip()
	if slot_ID == -1:
		if drop_if_full:
			drop_equipped(0, null)
		return
	grip.remove_child(held)
	inventory.stow(slot_ID, held)

func set_hand(item: Item):
	if item == null:
		stow_equipped()
		return
	set_item(item, true)
	grip.transform = item.get_hold_transform()
	if item.get_parent():
		item.get_parent().remove_child(item)
	grip.add_child(item)
	item.transform = Transform3D.IDENTITY
	item.reset_physics_interpolation()

# Held/stowed items are frozen and have every collision shape and layer disabled
func set_item(item: Node3D, held: bool):
	if item is RigidBody3D:
		item.freeze = held
		if held:
			item.linear_velocity = Vector3.ZERO
			item.angular_velocity = Vector3.ZERO
	if item is CollisionObject3D:
		if held and not item.has_meta("_resting_layers"):
			item.set_meta("_resting_layers", Vector2i(item.collision_layer, item.collision_mask))
			item.collision_layer = 0
			item.collision_mask = 0
		elif not held and item.has_meta("_resting_layers"):
			var layers: Vector2i = item.get_meta("_resting_layers")
			item.collision_layer = layers.x
			item.collision_mask = layers.y
			item.remove_meta("_resting_layers")
	for shape: Node in item.find_children("*", "CollisionShape3D", true, false):
		shape.disabled = held

func pickup(item: Item):
	var item_data: ItemData = ItemDB.get_item(item.item_ID)
	var slot_ID: int = inventory.pickup(item_data, item.display_name)
	if slot_ID == -1:
		return # storage full: leave the item where it is
	AudioManager.play_sfx(PICKUP_SOUND, null, &"World")
	set_item(item, true)
	if item.get_parent():
		item.get_parent().remove_child(item)
	inventory.stow(slot_ID, item)

func drop_equipped(slot_ID: int, item_data: ItemData):
	var equipped: Item = get_equipped()
	if !is_equipped():
		return
	inventory.remove_equipped()
	drop_item_to_world(equipped)
	inventory.drop_equipped()

# Places the item on the surface being aimed at (within reach), otherwise tosses it
# gently forward. Either way it lands in its resting orientation, facing the player's way.
func drop_item_to_world(item: Item):
	if item.get_parent():
		item.get_parent().remove_child(item)
	get_parent().add_child(item)

	var view: Transform3D = camera_3d.global_transform
	var forward: Vector3 = -view.basis.z
	var rest := Basis(Vector3.UP, yaw) * Basis.from_euler(item.drop_rotation_degrees * PI / 180.0)
	var local_bounds: AABB = _item_bounds(item)

	var query := PhysicsRayQueryParameters3D.create(view.origin, view.origin + forward * DROP_REACH)
	query.exclude = [get_rid()]
	query.collision_mask = 1 | Item.ITEM_DEFAULT_COLLISION_LAYER
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)

	var drop_position: Vector3
	var on_surface := false
	var placed := false
	if hit and item.placeable:
		var normal: Vector3 = hit.normal
		# push the item out along the surface normal by its extent in that direction
		drop_position = hit.position + normal * (_extent_along(rest, local_bounds, -normal) + PLACE_GAP)
		on_surface = true
		placed = normal.y > 0.7 # resting on a floor/table rather than against a wall
	else:
		var distance: float = DROP_FORWARD
		if hit:
			distance = min(distance, view.origin.distance_to(hit.position) - 0.2)
		drop_position = view.origin + forward * max(distance, 0.2)

	item.global_transform = Transform3D(rest, drop_position)
	item.reset_physics_interpolation()
	set_item(item, false)
	var body: Node = item # Item's static type doesn't know it is also a RigidBody3D
	if body is RigidBody3D:
		body.angular_velocity = Vector3.ZERO
		if placed:
			body.linear_velocity = Vector3.ZERO
			AudioManager.play_sfx(IMPACT_SOUND, drop_position)
		elif on_surface:
			body.linear_velocity = velocity # set against a wall: just let it fall
			thud_on_landing(body)
		else:
			body.linear_velocity = velocity + forward * DROP_TOSS_SPEED
			thud_on_landing(body)

# A tossed item thuds when it first hits something
func thud_on_landing(body: RigidBody3D) -> void:
	var was_monitoring: bool = body.contact_monitor
	body.contact_monitor = true
	body.max_contacts_reported = maxi(body.max_contacts_reported, 1)
	body.body_entered.connect(func(_other: Node) -> void:
		AudioManager.play_sfx(IMPACT_SOUND, body.global_position)
		body.set_deferred("contact_monitor", was_monitoring), CONNECT_ONE_SHOT)

# ---------------------------------------------------------------------------
# Footsteps: one every STRIDE metres walked on the floor, plus one on landing.
# A floor picks its sound with metadata "footstep" ("tile"); anything else is wood.

const STRIDE: float = 1.9
const FOOTSTEPS: Dictionary[String, SoundData] = {
	"wood": preload("res://audio/sfx/player/footstep_wood.tres"),
	"tile": preload("res://audio/sfx/player/footstep_tile.tres"),
}
var stride_left: float = STRIDE * 0.5
var was_on_floor: bool = true

# Called by the Moveable state after move_and_slide()
func update_footsteps(delta: float) -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not was_on_floor:
		play_footstep()
		stride_left = STRIDE * 0.5
	was_on_floor = on_floor
	if not on_floor:
		return
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if speed < 0.5:
		stride_left = STRIDE * 0.5 # next step comes soon after starting to walk
		return
	stride_left -= speed * delta
	if stride_left <= 0.0:
		stride_left += STRIDE
		play_footstep()

func play_footstep() -> void:
	var surface: String = "wood"
	for i in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		if collision.get_normal().y > 0.7:
			var floor_node: Object = collision.get_collider()
			if floor_node and floor_node.has_meta(&"footstep"):
				surface = floor_node.get_meta(&"footstep")
			break
	AudioManager.play_sfx(FOOTSTEPS.get(surface, FOOTSTEPS["wood"]))

# Item-space bounds of all of the item's meshes
func _item_bounds(item: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	var to_item: Transform3D = item.global_transform.affine_inverse()
	for mesh_instance: Node in item.find_children("*", "MeshInstance3D", true, false):
		if mesh_instance.mesh == null:
			continue
		var box: AABB = (to_item * mesh_instance.global_transform) * mesh_instance.mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds

# How far the (rotated) bounds reach from the item's origin in the given direction
func _extent_along(rest: Basis, bounds: AABB, direction: Vector3) -> float:
	var extent := 0.0
	for i in 8:
		extent = max(extent, (rest * bounds.get_endpoint(i)).dot(direction))
	return extent

func is_equipped() -> bool:
	return grip.get_child_count() > 0

# requires hand not empty
func get_equipped() -> Item:
	if grip.get_child_count() == 0:
		return null
	var item := grip.get_child(0)
	if item is Item:
		return item
	return null

func equip_from_storage(slot_ID: int, item_data: ItemData):
	#print("equip_from_storage ", item_data.display_name)
	var item: Item = inventory.take_stowed(slot_ID)
	if item == null:
		item = item_data.scene.instantiate()
	equip(item)
	inventory.remove_from_storage(slot_ID)

# "Unequip" in the equipped slot's menu: back into storage, kept in hand if it's full
func unequip_to_storage(_slot_ID: int, _item_data: ItemData) -> void:
	stow_equipped(false)

func drop_from_storage(slot_ID: int, item_data: ItemData):
	#print("drop_from_storage ", item_data.display_name)
	var item: Item = inventory.take_stowed(slot_ID)
	if item == null:
		item = item_data.scene.instantiate()
	drop_item_to_world(item)
	inventory.remove_from_storage(slot_ID)
