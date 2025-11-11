# Snake.gd (Godot 4) – wrap + head/body/tail + CORNER (diagonal / entry-turn modes)
extends Node2D

signal ate_food(new_food_cell: Vector2i)
signal died

@export var cell_size: int = 32
@export var grid_size: Vector2i = Vector2i(20, 15)
@export var start_length: int = 3

# Textures
@export var head_tex: Texture2D
@export var body_tex: Texture2D
@export var tail_tex: Texture2D
@export var corner_tex: Texture2D

# Base angles (برای آرت‌های «رو به بالا» معمولاً 90 مناسب است)
@export var head_base_angle: float = 90.0
@export var body_base_angle: float = 90.0
@export var tail_base_angle: float = 90.0

# --- Corner options ---
enum CornerMode { DIAGONAL, ENTRY_TURN }
@export var corner_mode: CornerMode = CornerMode.DIAGONAL

# حالت DIAGONAL: زاویهٔ گوشه = زاویهٔ (to_prev + to_next) + corner_diag_offset
@export var corner_diag_offset: float = 45.0  # اگر درست نشد: -45 / 45 / 135 / -135

# حالت ENTRY_TURN: زاویهٔ گوشه = angle(v_in) ± 90 + corner_entry_offset
@export var corner_entry_offset: float = 0.0  # اگر فقط یک جهت درست بود: 0 / 90 / 180 / -90

# Tail direction fix
@export var tail_points_to_head: bool = true

# Wrap on edges
@export var wrap_edges: bool = true

var direction: Vector2i = Vector2i(1, 0)
var next_direction: Vector2i = Vector2i(1, 0)
var body: Array[Vector2i] = []
var grow: bool = false

var head_sprite: Sprite2D
var body_container: Node2D

func _ready() -> void:
	if body_container == null:
		body_container = Node2D.new()
		body_container.name = "BodyContainer"
		add_child(body_container)
	if head_sprite == null:
		head_sprite = Sprite2D.new()
		head_sprite.name = "HeadSprite"
		head_sprite.centered = true
		add_child(head_sprite)
	z_index = 0
	reset()

func reset() -> void:
	var center: Vector2i = Vector2i(grid_size.x / 2, grid_size.y / 2)
	body.clear()
	for i in range(start_length):
		body.append(center - Vector2i(i, 0))  # شروع افقی به راست
	direction = Vector2i(1, 0)
	next_direction = direction
	grow = false
	_sync_visual_positions()

func set_next_direction(dir: Vector2i) -> void:
	if body.size() > 1 and dir == -direction:
		return
	if abs(dir.x) + abs(dir.y) != 1:
		return
	next_direction = dir
	_update_head_rotation_preview()

func step(food_cell: Vector2i) -> void:
	direction = next_direction
	var new_head: Vector2i = body[0] + direction

	if wrap_edges:
		new_head.x = int((new_head.x + grid_size.x) % grid_size.x)
		new_head.y = int((new_head.y + grid_size.y) % grid_size.y)
	else:
		if new_head.x < 0 or new_head.y < 0 or new_head.x >= grid_size.x or new_head.y >= grid_size.y:
			emit_signal("died")
			return

	# برخورد با بدن
	var check_range: int = body.size() if grow else body.size() - 1
	for i in range(1, check_range):
		if body[i] == new_head:
			emit_signal("died")
			return

	body.insert(0, new_head)
	var ate: bool = (new_head == food_cell)
	if ate:
		grow = true
		emit_signal("ate_food", _pick_new_food_cell())
	if not grow:
		body.pop_back()
	grow = false

	_sync_visual_positions()

func get_body_cells() -> Array[Vector2i]:
	return body.duplicate()

func _pick_new_food_cell() -> Vector2i:
	var occupied: Dictionary = {}
	for c in body:
		occupied[c] = true
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var attempts: int = 0
	while attempts < 1000:
		var candidate: Vector2i = Vector2i(
			rng.randi_range(0, grid_size.x - 1),
			rng.randi_range(0, grid_size.y - 1)
		)
		if not occupied.has(candidate):
			return candidate
		attempts += 1
	return body[0]

# ---------------- visuals ----------------
func _sync_visual_positions() -> void:
	var needed: int = max(body.size() - 1, 0)

	while body_container.get_child_count() < needed:
		var spr_add: Sprite2D = Sprite2D.new()
		spr_add.centered = true
		body_container.add_child(spr_add)
	while body_container.get_child_count() > needed:
		var to_remove: Node = body_container.get_child(body_container.get_child_count() - 1)
		to_remove.queue_free()

	# Head
	if head_sprite != null:
		head_sprite.texture = head_tex
		head_sprite.position = _cell_to_center(body[0])
		head_sprite.rotation_degrees = head_base_angle + _calc_head_angle()
		_fit_sprite_to_cell(head_sprite)

	# Body + Tail
	for i in range(1, body.size()):
		var spr: Sprite2D = body_container.get_child(i - 1) as Sprite2D
		if spr == null:
			continue
		spr.position = _cell_to_center(body[i])

		if i == body.size() - 1:
			# Tail
			var tail_vec: Vector2i = (body[i] - body[i - 1]) if tail_points_to_head else (body[i - 1] - body[i])
			spr.texture = (tail_tex if tail_tex != null else body_tex)
			spr.rotation_degrees = tail_base_angle + _dir_to_angle(tail_vec)
		else:
			# Middle piece (straight or corner)
			var prev: Vector2i = body[i - 1]
			var curr: Vector2i = body[i]
			var next: Vector2i = body[i + 1]

			var to_prev: Vector2i = prev - curr   # به سمت سر
			var to_next: Vector2i = next - curr   # به سمت دم

			if to_prev == -to_next or to_prev == to_next:
				# خط مستقیم (افقی/عمودی)
				spr.texture = body_tex
				spr.rotation_degrees = body_base_angle + _dir_to_angle(to_prev)
			else:
				# Corner
				spr.texture = (corner_tex if corner_tex != null else body_tex)
				var ang: float
				if corner_mode == CornerMode.DIAGONAL:
					var diag: Vector2i = to_prev + to_next                 # (±1, ±1)
					ang = rad_to_deg(atan2(float(diag.y), float(diag.x)))  # -135,-45,45,135
					ang += corner_diag_offset
				else:
					var base: float = _dir_to_angle(to_prev)
					var cross: int = to_prev.x * to_next.y - to_prev.y * to_next.x  # +1: CCW (چپ), -1: CW (راست)
					var delta: float = 90.0 if cross > 0 else -90.0
					ang = base + delta + corner_entry_offset
				spr.rotation_degrees = ang

		_fit_sprite_to_cell(spr)

func _update_head_rotation_preview() -> void:
	if head_sprite == null or body.is_empty():
		return
	head_sprite.rotation_degrees = head_base_angle + _calc_head_angle()

func _calc_head_angle() -> float:
	if body.size() >= 2:
		var head_vec: Vector2i = body[0] - body[1]
		return _dir_to_angle(head_vec)
	else:
		return _dir_to_angle(next_direction)

func _cell_to_center(c: Vector2i) -> Vector2:
	return Vector2(c * cell_size) + Vector2(cell_size / 2, cell_size / 2)

func _fit_sprite_to_cell(spr: Sprite2D) -> void:
	if spr.texture == null:
		return
	var tw: int = max(spr.texture.get_width(), 1)
	var th: int = max(spr.texture.get_height(), 1)
	var sx: float = float(cell_size) / float(tw)
	var sy: float = float(cell_size) / float(th)
	var s: float = min(sx, sy)
	spr.scale = Vector2(s, s)

func _dir_to_angle(d: Vector2i) -> float:
	# راست=0، بالا=-90، چپ=180، پایین=90
	if d == Vector2i(1, 0): return 0.0
	if d == Vector2i(0, -1): return -90.0
	if d == Vector2i(-1, 0): return 180.0
	if d == Vector2i(0, 1): return 90.0
	return 0.0
