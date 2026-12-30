extends Node3D

@export var animation_phase := 0.0
var elapsed := 0.0
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _head: MeshInstance3D

func _ready() -> void:
	_left_arm = get_node_or_null("FarmerArmLeft") as MeshInstance3D
	_right_arm = get_node_or_null("FarmerArmRight") as MeshInstance3D
	_head = get_node_or_null("FarmerHead") as MeshInstance3D

func _process(delta: float) -> void:
	elapsed += delta
	var sway := sin(elapsed * 1.25 + animation_phase)
	if _left_arm != null:
		_left_arm.rotation.z = sway * 0.10
	if _right_arm != null:
		_right_arm.rotation.z = -sway * 0.10
	if _head != null:
		_head.rotation.y = sin(elapsed * 0.42 + animation_phase) * 0.18
	rotation.y = sin(elapsed * 0.24 + animation_phase) * 0.08
	# Slow alternating work-like arm movement; restrained so it reads as idle farming activity.
	if _left_arm != null:
		_left_arm.rotation.x = sin(elapsed * 0.72 + animation_phase) * 0.12
	if _right_arm != null:
		_right_arm.rotation.x = -sin(elapsed * 0.72 + animation_phase + 0.8) * 0.12
