extends Node2D

@onready var bg_node: Node = get_node_or_null("Background")     # TextureRect / ColorRect
@onready var snake: Node2D = $Snake
@onready var food: Node2D = $Food
@onready var step_timer: Timer = get_node_or_null("StepTimer") as Timer

# UI (اختیاری، اگه نباشه بازی میاد بالا)
@onready var game_over_screen: Control = get_node_or_null("UI/GameOverScreen")
@onready var retry_button: Button = get_node_or_null("UI/GameOverScreen/RetryButton")

@export var cell_size: int = 32
@export var step_time: float = 0.15

var grid_size: Vector2i = Vector2i(20, 15)
var score: int = 0
var alive: bool = true
var pending_food_cell: Vector2i = Vector2i(10, 7)

func _ready() -> void:
	# تضمین تایمر مثل قبل
	if step_timer == null:
		step_timer = Timer.new()
		step_timer.name = "StepTimer"
		step_timer.one_shot = false
		add_child(step_timer)
	step_timer.wait_time = step_time
	if not step_timer.timeout.is_connected(_on_step):
		step_timer.timeout.connect(_on_step)

	# واکنش به تغییر اندازه پنجره – همون قبلی
	get_viewport().size_changed.connect(_on_window_resized)
	_apply_layout()

	# همسان‌سازی مار و غذا – همون قبلی
	snake.cell_size = cell_size
	snake.grid_size = grid_size
	food.cell_size = cell_size
	food.grid_size = grid_size

	# اتصال سیگنال‌های مار – همون قبلی
	if not snake.ate_food.is_connected(_on_snake_ate_food):
		snake.ate_food.connect(_on_snake_ate_food)
	if not snake.died.is_connected(_on_snake_died):
		snake.died.connect(_on_snake_died)

	# UI: اگه هست، وصلش کن
	if game_over_screen != null:
		game_over_screen.visible = false
	if retry_button != null and not retry_button.pressed.is_connected(_on_retry_pressed):
		retry_button.pressed.connect(_on_retry_pressed)

	# غذا رو بذار
	food.set_cell(pending_food_cell)

	alive = true
	score = 0
	step_timer.start()

func _process(_delta: float) -> void:
	if not alive:
		return
	if Input.is_action_just_pressed("ui_up"):
		snake.set_next_direction(Vector2i(0, -1))
	elif Input.is_action_just_pressed("ui_down"):
		snake.set_next_direction(Vector2i(0, 1))
	elif Input.is_action_just_pressed("ui_left"):
		snake.set_next_direction(Vector2i(-1, 0))
	elif Input.is_action_just_pressed("ui_right"):
		snake.set_next_direction(Vector2i(1, 0))

func _on_step() -> void:
	if not alive:
		return
	snake.step(pending_food_cell)

func _on_snake_ate_food(new_food_cell: Vector2i) -> void:
	score += 1
	pending_food_cell = new_food_cell
	food.set_cell(pending_food_cell)

func _on_snake_died() -> void:
	# قبلاً اینجا بلافاصله ری‌استارت می‌کردیم
	alive = false
	step_timer.stop()
	# فقط اگه UI داریم، نشونش بده
	if game_over_screen != null:
		game_over_screen.visible = true

func _on_retry_pressed() -> void:
	# مخفی کن
	if game_over_screen != null:
		game_over_screen.visible = false

	# همون ریست قبلی
	_restart()

func _restart() -> void:
	score = 0
	# غذا وسط گرید
	pending_food_cell = Vector2i(grid_size.x / 2, grid_size.y / 2)
	snake.reset()
	food.set_cell(pending_food_cell)
	alive = true
	step_timer.start()

# ---------------- layout قبلی ----------------
func _on_window_resized() -> void:
	_apply_layout()

func _apply_layout() -> void:
	var vp: Vector2 = get_viewport_rect().size

	var cols: int = int(floor(vp.x / float(cell_size)))
	var rows: int = int(floor(vp.y / float(cell_size)))
	cols = max(cols, 5)
	rows = max(rows, 5)
	grid_size = Vector2i(cols, rows)

	var board_px: Vector2 = Vector2(cols * cell_size, rows * cell_size)

	_fill_background_full_window(vp)

	if is_instance_valid(snake):
		snake.grid_size = grid_size
		snake.cell_size = cell_size
	if is_instance_valid(food):
		food.grid_size = grid_size
		food.cell_size = cell_size

func _fill_background_full_window(vp: Vector2) -> void:
	if bg_node != null and bg_node is TextureRect:
		var t: TextureRect = bg_node as TextureRect
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.offset_left = 0
		t.offset_top = 0
		t.offset_right = 0
		t.offset_bottom = 0
		t.size = vp
		t.stretch_mode = TextureRect.STRETCH_TILE
		t.z_index = -100
		return

	if bg_node != null and bg_node is Control:
		var c: Control = bg_node as Control
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.offset_left = 0
		c.offset_top = 0
		c.offset_right = 0
		c.offset_bottom = 0
		c.size = vp
		c.z_index = -100
		return

	if bg_node == null:
		var cr: ColorRect = ColorRect.new()
		cr.name = "Background"
		cr.color = Color(0.2, 0.8, 0.2, 1.0)
		add_child(cr)
		bg_node = cr
		_fill_background_full_window(vp)
