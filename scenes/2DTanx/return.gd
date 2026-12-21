extends Node2D

func _ready() -> void:
	var hint := Label.new()
	hint.text = "2D Tanx   /   Map preview        ESC    Back to the platformer"
	hint.add_theme_constant_override("outline_size", 7)
	hint.position = Vector2(24,16)
	add_child(hint)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/2D_MiniGame.tscn")
