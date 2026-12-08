extends Node3D

# A gallery of every item in ItemDB: one pedestal per item in a row along the
# back wall, each with the item's name floating above it. The pedestals and room
# are built from ItemDB at load time, so a new item shows up here without
# touching this scene. The items are the real ones: they can be picked up,
# equipped and used. Floor, walls and ceiling share one tile material.

const SPACING: float = 1.3
const PEDESTAL_HEIGHT: float = 1.0
const PEDESTAL_TOP: float = 0.5
const ROW_Z: float = -2.0
const ROOM_DEPTH: float = 7.0
const ROOM_HEIGHT: float = 3.2
const MARGIN: float = 1.5

@export var wall_material: Material
@export var pedestal_material: Material
@export var label_font: Font

@onready var player: Node3D = $Player

func _ready() -> void:
	AudioManager.play_music(preload("res://audio/music/main_menu.ogg"))
	var items: Array = ItemDB.items.values()
	items.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.display_name < b.display_name)
	var width: float = maxf(items.size() * SPACING + MARGIN * 2.0, 6.0)
	build_room(width)
	for i in items.size():
		var x: float = (i - (items.size() - 1) / 2.0) * SPACING
		add_exhibit(items[i], Vector3(x, 0, ROW_Z))
	# start in the middle of the room, facing the row
	player.global_position = Vector3(0, 1, ROOM_DEPTH / 2.0 + ROW_Z - 0.5)

func build_room(width: float) -> void:
	var centre_z: float = ROW_Z - 1.0 + ROOM_DEPTH / 2.0
	# same tiles as the walls and ceiling
	var floor_box := add_box(Vector3(0, -0.5, centre_z), Vector3(width, 1, ROOM_DEPTH), wall_material)
	floor_box.add_to_group(&"ItemZone")
	floor_box.set_meta(&"footstep", "tile")
	add_box(Vector3(0, ROOM_HEIGHT + 0.1, centre_z), Vector3(width, 0.2, ROOM_DEPTH), wall_material)
	add_box(Vector3(0, ROOM_HEIGHT / 2.0, centre_z - ROOM_DEPTH / 2.0 - 0.1), Vector3(width, ROOM_HEIGHT, 0.2), wall_material)
	add_box(Vector3(0, ROOM_HEIGHT / 2.0, centre_z + ROOM_DEPTH / 2.0 + 0.1), Vector3(width, ROOM_HEIGHT, 0.2), wall_material)
	add_box(Vector3(-width / 2.0 - 0.1, ROOM_HEIGHT / 2.0, centre_z), Vector3(0.2, ROOM_HEIGHT, ROOM_DEPTH), wall_material)
	add_box(Vector3(width / 2.0 + 0.1, ROOM_HEIGHT / 2.0, centre_z), Vector3(0.2, ROOM_HEIGHT, ROOM_DEPTH), wall_material)
	# a light over every couple of metres of the row
	var lights: int = ceili(width / 4.0)
	for i in lights:
		var light := OmniLight3D.new()
		light.position = Vector3((i - (lights - 1) / 2.0) * (width / lights), 2.3, ROW_Z + 1.2)
		light.omni_range = 4.0
		light.light_energy = 0.45
		light.shadow_enabled = true
		add_child(light)

func add_box(pos: Vector3, size: Vector3, material: Material) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.position = pos
	box.size = size
	box.material = material
	box.use_collision = true
	add_child(box)
	return box

func add_exhibit(data: ItemData, base: Vector3) -> void:
	add_box(base + Vector3(0, PEDESTAL_HEIGHT / 2.0, 0), Vector3(PEDESTAL_TOP, PEDESTAL_HEIGHT, PEDESTAL_TOP), pedestal_material)
	var top: float = base.y + PEDESTAL_HEIGHT
	var item_height: float = 0.0
	if data.scene:
		var item: Node3D = data.scene.instantiate()
		if item is RigidBody3D:
			# stays put until the player takes it
			(item as RigidBody3D).freeze = true
		add_child(item)
		# sit the item's lowest point on the pedestal, centred on it
		var bounds: AABB = mesh_bounds(item)
		var centre: Vector3 = bounds.get_center()
		item.global_position = Vector3(base.x - centre.x, top - bounds.position.y + 0.005, base.z - centre.z)
		item_height = bounds.size.y
	var label := Label3D.new()
	label.text = data.display_name
	label.font = label_font
	label.font_size = 48
	label.outline_size = 12
	label.modulate = Color(0.925, 0.898, 0.835)
	label.outline_modulate = Color(0.051, 0.047, 0.043)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	# just above the item (tall ones like the sword push their label up)
	label.position = base + Vector3(0, top + maxf(item_height, 0.3) + 0.3, 0)
	add_child(label)

# The combined bounds of an item's meshes, relative to the item's origin
func mesh_bounds(item: Node3D) -> AABB:
	var bounds := AABB()
	var first: bool = true
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		var box: AABB = item.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds
