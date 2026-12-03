extends Talkable
class_name NPC

# Round bald head, short torso and floating hands that hover and bob.
# Skin (head + hands) and shirt (torso) come from NPCPalette.
# The face is a pixel-art texture on a sphere just outside the head; each
# expression has a closed-mouth and a talking frame in faces/.

# Index into NPCPalette.SKINS / SHIRTS; -1 picks one at random each load
@export_range(-1, 9) var skin_index: int = -1
@export_range(-1, 6) var shirt_index: int = -1
# Face shown when not told otherwise; dialogue tags like [#happy] change it
@export_enum("neutral", "happy", "sad", "angry", "surprised") var expression: String = "neutral"

const FACES: Dictionary[String, Array] = {
	"neutral": [preload("res://interactables/NPC/faces/neutral.png"), preload("res://interactables/NPC/faces/neutral_talk.png")],
	"happy": [preload("res://interactables/NPC/faces/happy.png"), preload("res://interactables/NPC/faces/happy_talk.png")],
	"sad": [preload("res://interactables/NPC/faces/sad.png"), preload("res://interactables/NPC/faces/sad_talk.png")],
	"angry": [preload("res://interactables/NPC/faces/angry.png"), preload("res://interactables/NPC/faces/angry_talk.png")],
	"surprised": [preload("res://interactables/NPC/faces/surprised.png"), preload("res://interactables/NPC/faces/surprised_talk.png")],
}

const BOB_HEIGHT: float = 0.04
const BOB_SPEED: float = 2.0

@onready var visual: Node3D = $Visual
@onready var face: MeshInstance3D = $Visual/Face
var face_material := StandardMaterial3D.new()
var current_expression: String
var bob_phase: float = randf() * TAU

# Toggled by the "talking" animation
var mouth_open: bool = false:
	set(value):
		mouth_open = value
		update_face()

func _ready() -> void:
	super()
	var skin: Color = NPCPalette.pick(NPCPalette.SKINS, skin_index)
	var shirt: Color = NPCPalette.pick(NPCPalette.SHIRTS, shirt_index)
	for part: String in ["Head", "Hand_L", "Hand_R"]:
		paint(visual.get_node(part), skin)
	paint(visual.get_node("Torso"), shirt)

	face_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face_material.roughness = 0.9
	face.material_override = face_material
	reset_expression()

func _process(delta: float) -> void:
	bob_phase += delta * BOB_SPEED
	visual.position.y = sin(bob_phase) * BOB_HEIGHT

# Shows one of FACES; returns false for unknown names
func set_expression(name: String) -> bool:
	if not FACES.has(name):
		return false
	current_expression = name
	update_face()
	return true

func reset_expression() -> void:
	set_expression(expression)

func update_face() -> void:
	if current_expression.is_empty():
		return
	face_material.albedo_texture = FACES[current_expression][1 if mouth_open else 0]

# each NPC gets its own material so colors don't leak between instances
func paint(mesh: MeshInstance3D, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material_override = material
