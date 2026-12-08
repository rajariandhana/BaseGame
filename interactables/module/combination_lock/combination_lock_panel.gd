extends ModulePanel3D

# 3D sample module: click a dial to turn it to the next digit. Unlocks when the
# dials show the lock's `code`. module.state keeps "digits" between visits.

const DIGITS: int = 10
const STEP: float = TAU / DIGITS
const TURN_TIME: float = 0.15
const DIGIT_COLOR: Color = Color(0.051, 0.047, 0.043)

@onready var title: Label = %Title
@onready var status: Label = %Status
@onready var close_button: Button = %CloseButton
@onready var dials: Array[StaticBody3D] = [%Dial1, %Dial2, %Dial3]

const FONT: FontFile = preload("res://UI/fonts/monogram/monogram-extended.ttf")

var digits: Array[int] = []
var unlocked: bool = false

func _setup_panel() -> void:
	title.text = module.display_name
	if module.state.has("digits"):
		digits.assign(module.state["digits"])
	else:
		digits.assign([0, 0, 0])
	for i in dials.size():
		add_numbers(dials[i])
		dials[i].rotation.x = digits[i] * STEP
		on_click(dials[i], turn.bind(i))
	close_button.pressed.connect(request_close)
	status.text = "Click a dial to turn it"

# Puts 0-9 around the dial's rim; digit d faces the camera at rotation.x = d * STEP.
# The dial is a 10-sided prism, turned half a step so each digit sits on a flat face.
func add_numbers(dial: StaticBody3D) -> void:
	var mesh: MeshInstance3D = dial.get_node("Mesh")
	mesh.rotate(Vector3.RIGHT, STEP / 2)
	var radius: float = (mesh.mesh as CylinderMesh).top_radius * cos(PI / DIGITS) + 0.002
	for d in DIGITS:
		var label := Label3D.new()
		label.text = str(d)
		label.font = FONT
		label.font_size = 96
		label.pixel_size = 0.0012
		label.outline_size = 0
		label.modulate = DIGIT_COLOR
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		label.double_sided = false
		var angle: float = d * STEP
		label.position = Vector3(0, radius * sin(angle), radius * cos(angle))
		label.rotation.x = -angle
		dial.add_child(label)

func turn(_dial: StaticBody3D, index: int) -> void:
	if unlocked:
		return
	digits[index] = (digits[index] + 1) % DIGITS
	AudioManager.play_sfx(preload("res://audio/sfx/world/dial_tick.tres"))
	module.state["digits"] = digits.duplicate()
	# keep turning the same way, past 9 back to 0
	var dial: StaticBody3D = dials[index]
	var tween: Tween = create_tween()
	tween.tween_property(dial, "rotation:x", dial.rotation.x + STEP, TURN_TIME)
	if "".join(digits.map(str)) == module.code:
		unlocked = true
		status.text = "Unlocked!"
		await tween.finished
		complete()
