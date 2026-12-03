extends Item

# maybe make it into a list so key can open more doors? vice versa
@export var door_id: String
# The key's metal (brass by default); each key gets its own material, so keys in
# the same scene can differ (e.g. a silver desk key and a brass door key)
@export var metal_color: Color = Color(0.8, 0.62, 0.26)

# func _ready() -> void:
# 	interactions[Inputs.Keys.USE_PRIMARY] = "Lock / Unlock"

func _ready_item() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = metal_color
	metal.roughness = 0.45
	for mesh: Node in find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = metal

func use_primary_on_object(door: Interactable):
	if door is Door or door is DoorHinge or door is SwingDoor or door is Drawer:
		door.toggle_lock(door_id);
