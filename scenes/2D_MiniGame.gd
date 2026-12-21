extends Node2D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	add_child(layer)
	var hint := Label.new()
	hint.text = "A / D   Move      SPACE   Jump      W   Enter door      ESC   Main menu"
	hint.position = Vector2(20, 12)
	hint.add_theme_constant_override("outline_size", 6)
	layer.add_child(hint)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/Main.tscn")
	elif event.is_action_pressed("move_forward") and $BananaPlayer2D.can_move:
		for door in [$Door1, $Door2]:
			if door.overlaps_body($BananaPlayer2D):
				$BananaPlayer2D.can_move = false
				door.get_node("AnimatedSprite2D").play("open")
				$AudioStreamPlayer.play()
				await get_tree().create_timer(1.5).timeout
				$BananaPlayer2D.hide()
				door.get_node("AnimatedSprite2D").play("close")
				await get_tree().create_timer(1).timeout
				var dest := "Main.tscn" if door == $Door1 else "2DTanx/2DTanx.tscn"
				get_tree().change_scene_to_file("res://scenes/" + dest)
				return
