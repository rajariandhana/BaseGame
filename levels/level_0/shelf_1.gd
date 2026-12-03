extends Node3D

@export var books: Array[Book] = []
@export var answers: Array[bool] = []

@onready var animation_player: AnimationPlayer = $AnimationPlayer

signal opened

var is_open: bool = false

func pull(book: Book, pullable: bool) -> void:
	if is_open:
		return
	if check():
		is_open = true
		animation_player.play("open_shelf")
		opened.emit()

func check() -> bool:
	for i in range(books.size()):
		if books[i].is_pulled != answers[i]:
			return false
	return true
