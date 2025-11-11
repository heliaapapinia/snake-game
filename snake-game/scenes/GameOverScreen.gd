extends Control

signal retry_pressed

func _ready():
	$Button.pressed.connect(_on_retry_pressed)
	visible = false

func show_screen():
	visible = true

func hide_screen():
	visible = false

func _on_retry_pressed():
	emit_signal("retry_pressed")
	hide_screen()
