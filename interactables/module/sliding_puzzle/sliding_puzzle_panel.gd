extends ModulePanel

# 3x3 sliding tile puzzle: click a tile next to the gap to slide it in.
# module.state keeps "tiles" (row by row, 0 is the gap) and "moves".
# If the module has a `picture`, tiles show its pieces (with a small number in the
# corner) and solving fills in the last piece so the whole picture shows.

const SIZE: int = 3
const SHUFFLE_MOVES: int = 80
const TILE_SIZE: Vector2 = Vector2(140, 140)

@onready var title: Label = %Title
@onready var grid: GridContainer = %Grid
@onready var status: Label = %Status
@onready var close_button: Button = %CloseButton

var tiles: Array[int] = []
var moves: int = 0
var buttons: Array[Button] = []
var pieces: Array[TextureRect] = []
var numbers: Array[Label] = []
var picture: Texture2D

func _setup_panel() -> void:
	title.text = module.display_name
	if module.state.has("tiles"):
		tiles.assign(module.state["tiles"])
		moves = module.state["moves"]
	else:
		tiles = shuffled()
		save()
	picture = module.get("picture")
	grid.columns = SIZE
	if picture:
		# pieces touch, so the picture reads as one image
		grid.add_theme_constant_override("h_separation", 2)
		grid.add_theme_constant_override("v_separation", 2)
	for i in SIZE * SIZE:
		var button := Button.new()
		button.custom_minimum_size = TILE_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 64)
		button.pressed.connect(slide.bind(i))
		grid.add_child(button)
		buttons.append(button)
		if picture:
			add_piece(button)
	close_button.pressed.connect(request_close)
	refresh()
	if picture:
		# stay open after solving so the picture can be read
		auto_close = false
		if is_solved():
			lock_tiles()
			reveal_picture()
			status.text = "Solved"

func slide(index: int) -> void:
	var gap: int = tiles.find(0)
	if not is_adjacent(index, gap):
		return
	tiles[gap] = tiles[index]
	tiles[index] = 0
	moves += 1
	save()
	refresh()
	if is_solved():
		status.text = "Solved in %d moves!" % moves
		if picture:
			reveal_picture()
		lock_tiles()
		complete()

func add_piece(button: Button) -> void:
	var piece := TextureRect.new()
	piece.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.stretch_mode = TextureRect.STRETCH_SCALE
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(piece)
	pieces.append(piece)
	var number := Label.new()
	number.theme_type_variation = &"CaptionLabel"
	number.position = Vector2(6, 0)
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(number)
	numbers.append(number)

# The part of the picture that tile `value` (1..8, or 9 for the last piece) shows
func piece_of(value: int) -> AtlasTexture:
	var side: float = picture.get_width() / float(SIZE)
	var atlas := AtlasTexture.new()
	atlas.atlas = picture
	atlas.region = Rect2(((value - 1) % SIZE) * side, ((value - 1) / SIZE) * side, side, side)
	return atlas

# ignore clicks rather than disabling, so the tiles keep their look
func lock_tiles() -> void:
	for button: Button in buttons:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE

func save() -> void:
	module.state["tiles"] = tiles.duplicate()
	module.state["moves"] = moves

func refresh() -> void:
	for i in buttons.size():
		var is_gap: bool = tiles[i] == 0
		buttons[i].text = "" if is_gap else str(tiles[i])
		buttons[i].disabled = is_gap
		buttons[i].self_modulate.a = 0.0 if is_gap else 1.0
		if picture:
			buttons[i].text = ""
			pieces[i].visible = not is_gap
			numbers[i].visible = not is_gap
			if not is_gap:
				pieces[i].texture = piece_of(tiles[i])
				numbers[i].text = str(tiles[i])
	status.text = "Moves: %d" % moves

# Shows the whole picture: fills the gap with the last piece and drops the numbers
func reveal_picture() -> void:
	var gap: int = tiles.find(0)
	pieces[gap].texture = piece_of(SIZE * SIZE)
	pieces[gap].visible = true
	buttons[gap].self_modulate.a = 1.0
	for number: Label in numbers:
		number.visible = false

func is_adjacent(a: int, b: int) -> bool:
	var row_a: int = a / SIZE
	var row_b: int = b / SIZE
	var col_a: int = a % SIZE
	var col_b: int = b % SIZE
	return abs(row_a - row_b) + abs(col_a - col_b) == 1

func is_solved() -> bool:
	return tiles == solved_tiles()

# 1, 2, ..., 8 then the gap
func solved_tiles() -> Array[int]:
	var result: Array[int] = []
	for i in range(1, SIZE * SIZE):
		result.append(i)
	result.append(0)
	return result

# Shuffles by sliding random tiles from the solved layout, so it's always solvable
func shuffled() -> Array[int]:
	var result: Array[int] = solved_tiles()
	while result == solved_tiles():
		var gap: int = result.find(0)
		var previous_gap: int = -1
		for i in SHUFFLE_MOVES:
			var options: Array[int] = []
			for cell in result.size():
				if cell != previous_gap and is_adjacent(cell, gap):
					options.append(cell)
			var cell: int = options.pick_random()
			result[gap] = result[cell]
			result[cell] = 0
			previous_gap = gap
			gap = cell
	return result
