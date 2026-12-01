extends CanvasLayer
class_name DialoguePanel

# Shows a Talkable's Dialogue Manager conversation one line at a time.
# Dialogue Manager decides which line comes next (branches, conditions, $> calls);
# this panel only displays lines and collects the player's input.

signal text_submitted(text: String)

var current_talkable: Talkable
var current_line: DialogueLine = null
@onready var name_slot: Label = $DialogueBox/Panel/MarginContainer/VBoxContainer/HBoxContainer/NameSlot
@onready var dialogue_slot: Label = $DialogueBox/Panel/MarginContainer/VBoxContainer/DialogueSlot
@onready var next_key: Label = $DialogueBox/Panel/MarginContainer/VBoxContainer/HBoxContainer/NextKey
@onready var mcq_container: MarginContainer = $MCQContainer
@onready var oeq_container: MarginContainer = $OEQContainer
@onready var dark_layer: ColorRect = $DarkLayer

var animation_player: AnimationPlayer;

@export var moveable: State

@onready var state_machine: StateMachine = $StateMachine
@export var printing_state: State
@export var wait_next_state: State
@export var wait_mcq_state: State
@export var wait_oeq_state: State
@export var idle_state: State

func _ready() -> void:
	next_key.visible = false
	mcq_container.visible = false
	oeq_container.visible = false

	close()
	state_machine.init(self)

func begin(talkable: Talkable) -> void:
	current_talkable = talkable
	animation_player = talkable.animation_player
	name_slot.text = talkable.display_name
	dialogue_slot.text = ""
	show_line(await fetch_line(talkable.cue))

func open() -> void:
	visible = true
	state_machine.set_process(true)

func close() -> void:
	state_machine.set_process(false)
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	state_machine.process_input(event)

func _physics_process(delta: float) -> void:
	state_machine.process_physics(delta)

func _process(delta: float) -> void:
	state_machine.process_frame(delta)

# Called by WaitNext when the player presses E
func advance() -> void:
	show_line(await fetch_line(current_line.next_id))

# Called by WaitMCQ when the player picks a choice
func choose(response: DialogueResponse) -> void:
	show_line(await fetch_line(response.next_id))

# Asks Dialogue Manager for the next line. Idle while it runs, since it may
# run $> calls first (e.g. ask_text, which waits for the player).
func fetch_line(key: String) -> DialogueLine:
	state_machine.change_state(idle_state)
	return await DialogueManager.get_next_dialogue_line(current_talkable.dialogue, key, [self])

func show_line(line: DialogueLine) -> void:
	if current_talkable == null:
		return
	current_line = line
	if line == null:
		end()
		return
	name_slot.text = line.character if line.character != "" else current_talkable.display_name
	# [#happy] etc. on a line changes the speaker's face until another tag does
	if current_talkable.has_method("set_expression"):
		for tag: String in line.tags:
			current_talkable.set_expression(tag)
	state_machine.change_state(printing_state)

# Called by Printing once the line is shown
func wait() -> void:
	var choices: Array[DialogueResponse] = []
	for response: DialogueResponse in current_line.responses:
		if response.is_allowed:
			choices.append(response)
	if choices.is_empty() and current_line.time != "":
		# [next=N] or [next=auto] in the .dialogue file: move on by itself,
		# e.g. straight into an ask_text() input without pressing E
		var line: DialogueLine = current_line
		var seconds: float = line.text.length() * 0.02 if line.time == "auto" else line.time.to_float()
		state_machine.change_state(idle_state)
		if seconds > 0.0:
			await get_tree().create_timer(seconds).timeout
		if current_line == line:
			advance()
	elif choices.is_empty():
		state_machine.change_state(wait_next_state)
	else:
		wait_mcq_state.setup(choices)
		state_machine.change_state(wait_mcq_state)

# Call from a .dialogue file to let the player type an answer:
#   $> ask_text("player_name")
# The text is stored on GameManager under that property name.
func ask_text(property: String) -> void:
	state_machine.change_state(wait_oeq_state)
	var text: String = await text_submitted
	GameManager.set(property, text)
	state_machine.change_state(idle_state)

func end() -> void:
	if animation_player:
		if animation_player.is_playing():
			animation_player.stop()
		animation_player.play("RESET")
	animation_player = null

	if current_talkable and current_talkable.has_method("reset_expression"):
		current_talkable.reset_expression()
	current_talkable = null
	current_line = null
	state_machine.change_state(idle_state)
	GameManager.get_player().state_machine.change_state(moveable)
