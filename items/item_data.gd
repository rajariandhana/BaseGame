extends Resource
class_name ItemData

@export var id: String
@export var display_name: String
@export var description: String
@export var scene: PackedScene
@export var icon: Texture2D
# Grams. Items with a weight can be put on a balance scale; 0 means it can't
@export var weight: float = 0.0
