extends Item

# Any colour Color() accepts (name or hex); instances usually set their own
@export var color: String = "#d9482b"
@onready var mesh_instance_3d: MeshInstance3D = $MeshInstance3D

func _ready_item() -> void:
	Utils.set_overlay_color(color, mesh_instance_3d)
