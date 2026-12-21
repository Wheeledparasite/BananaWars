extends RigidBody3D

func _on_timeout() -> void:
	angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
