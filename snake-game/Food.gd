# Food.gd (Godot 4) – sprite-based
extends Node2D

@export var cell_size: int = 32
@export var grid_size: Vector2i = Vector2i(20, 15)
@export var apple_tex: Texture2D

var cell: Vector2i = Vector2i(5, 5)
var sprite: Sprite2D

func _ready() -> void:
	if sprite == null:
		sprite = Sprite2D.new()
		add_child(sprite)
	sprite.texture = apple_tex
	z_index = 0
	_sync_visual()

func set_cell(new_cell: Vector2i) -> void:
	cell = new_cell
	_sync_visual()

func _sync_visual() -> void:
	position = Vector2(cell * cell_size) + Vector2(cell_size / 2, cell_size / 2)
	if sprite and sprite.texture:
		var tw: int = max(sprite.texture.get_width(), 1)
		var th: int = max(sprite.texture.get_height(), 1)
		var sx: float = float(cell_size) / float(tw)
		var sy: float = float(cell_size) / float(th)
		var s: float = min(sx, sy)
		sprite.scale = Vector2(s, s)
