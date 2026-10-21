@tool
extends Area3D
class_name TriggerArea

# optional helper node
@onready var handler: Node = get_node_or_null("Handler")

func _on_body_entered(body: Node3D) -> void:
	# pass
	# print("_on_body_entered")
	if Engine.is_editor_hint():
		return
	if body is CharacterBody3D and body is Player:
		# deferred: handlers may change scene, which must not happen inside a physics callback
		handle.call_deferred(body)
		# if handler and handler.has_method("handle"):
				# handler.handle(body);

func handle(player: Player) -> void:
	pass

func _on_body_exited(body: Node3D) -> void:
	pass
	# print("_on_body_exited")
