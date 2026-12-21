extends RigidBody3D

signal struck(offset: Vector3, force: Vector3)

func _on_apply_force(offset: Vector3, force: Vector3) -> void:
	apply_impulse(force, offset)
