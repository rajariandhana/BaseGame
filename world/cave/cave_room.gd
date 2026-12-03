@tool
extends StaticBody3D
class_name CaveRoom

# A box-shaped room dressed as a rocky cave: one continuous low-poly mesh, every
# face flat shaded in a few rock tones. The rock is only pushed outward (away from
# the room), so the room keeps a clear box shape inside and the player walks on
# flat invisible collision at the box's floor, walls and ceiling.
# Origin: centre of the floor. `opening` cuts a doorway in the -Z wall
# (x from position.x to end.x, y from position.y to end.y, in local units).

@export var size: Vector3 = Vector3(6, 3, 6):
	set(value):
		size = value
		rebuild()
@export var opening: Rect2 = Rect2(-3, 0, 1.2, 3):
	set(value):
		opening = value
		rebuild()
@export_group("Rock")
@export var cell: float = 0.55:
	set(value):
		cell = max(value, 0.1)
		rebuild()
# how far the walls and ceiling sink back, at most
@export var depth: float = 0.7:
	set(value):
		depth = value
		rebuild()
@export var floor_depth: float = 0.05:
	set(value):
		floor_depth = value
		rebuild()
@export var noise_seed: int = 3:
	set(value):
		noise_seed = value
		rebuild()
@export var rock_light: Color = Color(0.45, 0.41, 0.37):
	set(value):
		rock_light = value
		rebuild()
@export var rock_dark: Color = Color(0.29, 0.26, 0.23):
	set(value):
		rock_dark = value
		rebuild()
@export var floor_color: Color = Color(0.34, 0.3, 0.26):
	set(value):
		floor_color = value
		rebuild()

# rock near the opening stays flat so it meets the stairwell cleanly
const OPENING_FADE: float = 0.8
const COLLISION_THICKNESS: float = 0.2
const GENERATED_GROUP: StringName = &"_cave_generated"

var noise := FastNoiseLite.new()
# Off: the rock is drawn dark (see set_on, a light switch target)
var lit: bool = true
var rock_material: StandardMaterial3D
const DARK: float = 0.12
# low-frequency noise for the colour of rock patches
var tone_noise := FastNoiseLite.new()

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	if not is_node_ready():
		return
	for child in get_children():
		if child.is_in_group(GENERATED_GROUP):
			remove_child(child)
			child.queue_free()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.55
	noise.fractal_octaves = 2
	tone_noise.seed = noise_seed + 101
	tone_noise.frequency = 0.35
	build_mesh()
	build_collision()

# --- mesh ---

func build_mesh() -> void:
	var hx: float = size.x / 2
	var hz: float = size.z / 2
	# shared coordinate lists, so neighbouring faces have the same edge vertices
	var xs: PackedFloat32Array = splits([-hx, opening.position.x, opening.end.x, hx])
	var ys: PackedFloat32Array = splits([0.0, opening.position.y, opening.end.y, size.y])
	var zs: PackedFloat32Array = splits([-hz, hz])

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	# each face is a grid over two axes, with the third fixed on the box
	add_face(st, rng, xs, zs, func(a: float, b: float) -> Vector3: return Vector3(a, 0, b), Vector3.UP, true, false)
	add_face(st, rng, xs, zs, func(a: float, b: float) -> Vector3: return Vector3(a, size.y, b), Vector3.UP, false, false)
	add_face(st, rng, xs, ys, func(a: float, b: float) -> Vector3: return Vector3(a, b, -hz), Vector3.BACK, false, true)
	add_face(st, rng, xs, ys, func(a: float, b: float) -> Vector3: return Vector3(a, b, hz), Vector3.BACK, false, false)
	add_face(st, rng, zs, ys, func(a: float, b: float) -> Vector3: return Vector3(-hx, b, a), Vector3.RIGHT, false, false)
	add_face(st, rng, zs, ys, func(a: float, b: float) -> Vector3: return Vector3(hx, b, a), Vector3.RIGHT, false, false)

	var material := StandardMaterial3D.new()
	rock_material = material
	apply_lit()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	# seen from inside; no need to care about winding
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.name = "Rock"
	instance.mesh = st.commit()
	instance.material_override = material
	add_generated(instance)

func add_face(st: SurfaceTool, rng: RandomNumberGenerator, us: PackedFloat32Array, vs: PackedFloat32Array, point: Callable, axis: Vector3, is_floor: bool, has_opening: bool) -> void:
	var grid: Array = []
	for i in us.size():
		var column: Array[Vector3] = []
		for j in vs.size():
			var p: Vector3 = point.call(us[i], vs[j])
			var moved: Vector3 = p + displacement(p)
			# slide inner vertices around in the face's plane so the triangles aren't
			# a regular grid; edge vertices are shared with other faces, so they stay
			var inner: bool = i > 0 and j > 0 and i < us.size() - 1 and j < vs.size() - 1
			if inner and opening_fade(p) >= 1.0:
				var jitter := Vector3(noise.get_noise_3dv(p * 3.1 + Vector3(17, 0, 0)), noise.get_noise_3dv(p * 3.1 + Vector3(0, 31, 0)), noise.get_noise_3dv(p * 3.1 + Vector3(0, 0, 47)))
				jitter -= axis * jitter.dot(axis)
				moved += jitter * cell * 0.6
			column.append(moved)
		grid.append(column)
	var centre := Vector3(0, size.y / 2, 0)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			if has_opening and in_opening((us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2):
				continue
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i + 1][j]
			var c: Vector3 = grid[i + 1][j + 1]
			var d: Vector3 = grid[i][j + 1]
			add_triangle(st, rng, a, b, c, centre, is_floor)
			add_triangle(st, rng, a, c, d, centre, is_floor)

func add_triangle(st: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, b: Vector3, c: Vector3, centre: Vector3, is_floor: bool) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	# face the inside of the room
	if normal.dot(centre - (a + b + c) / 3) < 0:
		normal = -normal
	# patches of light and dark rock, with a little variation per face
	var tone: float = clampf(tone_noise.get_noise_3dv((a + b + c) / 3) * 0.9 + 0.5 + rng.randf_range(-0.1, 0.1), 0.0, 1.0)
	var color: Color
	if is_floor:
		color = floor_color.darkened(0.2 * (1.0 - tone))
	else:
		color = rock_dark.lerp(rock_light, tone)
	st.set_color(color)
	st.set_normal(normal)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func in_opening(x: float, y: float) -> bool:
	return x > opening.position.x and x < opening.end.x and y > opening.position.y and y < opening.end.y

# Pushes p away from the room along the box faces it lies on. Only depends on p,
# so a vertex shared by two faces moves the same way for both.
func displacement(p: Vector3) -> Vector3:
	var hx: float = size.x / 2
	var hz: float = size.z / 2
	var eps: float = 0.001
	var direction := Vector3.ZERO
	var amount: float = depth
	if absf(p.x + hx) < eps: direction.x -= 1
	if absf(p.x - hx) < eps: direction.x += 1
	if absf(p.z + hz) < eps: direction.z -= 1
	if absf(p.z - hz) < eps: direction.z += 1
	if absf(p.y - size.y) < eps: direction.y += 1
	if absf(p.y) < eps:
		direction.y -= 1
		amount = floor_depth
	if direction == Vector3.ZERO:
		return Vector3.ZERO
	var fade: float = opening_fade(p)
	var n: float = noise.get_noise_3dv(p) * 0.5 + 0.5
	return direction.normalized() * amount * fade * (0.2 + 0.8 * n)

# 0 at the opening's edge, 1 from OPENING_FADE away (distance on the -Z wall)
func opening_fade(p: Vector3) -> float:
	var dx: float = maxf(maxf(opening.position.x - p.x, p.x - opening.end.x), 0.0)
	var dz: float = p.z + size.z / 2
	return smoothstep(0.0, OPENING_FADE, sqrt(dx * dx + dz * dz))

# Breakpoints split into steps no longer than `cell`
func splits(points: Array) -> PackedFloat32Array:
	var sorted: Array = points.duplicate()
	sorted.sort()
	var out := PackedFloat32Array()
	for k in sorted.size() - 1:
		var from: float = sorted[k]
		var to: float = sorted[k + 1]
		if to - from < 0.0001:
			continue
		var count: int = maxi(1, ceili((to - from) / cell))
		for s in count:
			out.append(lerpf(from, to, float(s) / count))
	out.append(sorted[-1])
	return out

# Light switch target: dims the rock when the lights are off
func set_on(on: bool) -> void:
	lit = on
	apply_lit()

func apply_lit() -> void:
	if rock_material:
		rock_material.albedo_color = Color.WHITE if lit else Color(DARK, DARK, DARK)

# --- collision: flat boxes just outside the room's faces ---

func build_collision() -> void:
	var t: float = COLLISION_THICKNESS
	var hx: float = size.x / 2
	var hz: float = size.z / 2
	add_box(Vector3(0, -t / 2, 0), Vector3(size.x, t, size.z))
	add_box(Vector3(0, size.y + t / 2, 0), Vector3(size.x, t, size.z))
	add_box(Vector3(0, size.y / 2, hz + t / 2), Vector3(size.x, size.y, t))
	add_box(Vector3(-hx - t / 2, size.y / 2, 0), Vector3(t, size.y, size.z))
	add_box(Vector3(hx + t / 2, size.y / 2, 0), Vector3(t, size.y, size.z))
	# -Z wall, around the opening
	var z: float = -hz - t / 2
	if opening.position.x > -hx:
		var w: float = opening.position.x + hx
		add_box(Vector3(-hx + w / 2, size.y / 2, z), Vector3(w, size.y, t))
	if opening.end.x < hx:
		var w2: float = hx - opening.end.x
		add_box(Vector3(hx - w2 / 2, size.y / 2, z), Vector3(w2, size.y, t))
	if opening.end.y < size.y:
		var h: float = size.y - opening.end.y
		add_box(Vector3((opening.position.x + opening.end.x) / 2, size.y - h / 2, z), Vector3(opening.size.x, h, t))

func add_box(centre: Vector3, box_size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	shape.position = centre
	add_generated(shape)

func add_generated(node: Node) -> void:
	node.add_to_group(GENERATED_GROUP)
	# no owner, so the generated parts are never saved into the scene file
	add_child(node, true)
