extends CharacterBody2D

var can_move := true

func _physics_process(delta: float) -> void:
	if not can_move:
		return
	var walk := Input.get_axis("move_left", "move_right")
	velocity.x = move_toward(velocity.x, walk * 95, 1000 * delta)
	velocity.y += 120 * delta
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = -150
	move_and_slide()
	if walk:
		$AnimatedSprite2D.flip_h = walk < 0
	if velocity.length() > 0.5:
		$AnimatedSprite2D.play()
	else:
		$AnimatedSprite2D.pause()
