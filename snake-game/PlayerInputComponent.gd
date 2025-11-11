extends Node

signal input_detected(direction: Vector2)

func _process(_delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_just_pressed("ui_up"):
		dir = Vector2.UP
	elif Input.is_action_just_pressed("ui_down"):
		dir = Vector2.DOWN
	elif Input.is_action_just_pressed("ui_left"):
		dir = Vector2.LEFT
	elif Input.is_action_just_pressed("ui_right"):
		dir = Vector2.RIGHT

	if dir != Vector2.ZERO:
		emit_signal("input_detected", dir)
