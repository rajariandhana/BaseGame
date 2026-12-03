extends Interactable
class_name Talkable

# Runs a Dialogue Manager conversation when the player presses E.
# display_name is used as the speaker when a dialogue line has no "Name:" prefix.
# Branching, conditions and state changes live in the .dialogue file itself.
@export var dialogue: DialogueResource
@export var cue: String = "start"
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	super()
	reset()

func interact(action: Inputs.Keys, body: Node) -> void:
	match action:
		Inputs.Keys.E:
			if dialogue:
				GameManager.get_player().dialogue_panel.begin(self)

func get_focus() -> Focus:
	return Focus.DIALOGUE

func reset() -> void:
	interactions[Inputs.Keys.E] = "Talk"
