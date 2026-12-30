extends RigidBody3D
class_name CargoTrailer

@export var empty_mass_kg := 5200.0
@export var cargo_mass_kg := 0.0
@export var max_cargo_mass_kg := 25000.0

func _ready() -> void:
	mass = empty_mass_kg + cargo_mass_kg

func load_cargo(weight_kg: float) -> void:
	cargo_mass_kg = clampf(weight_kg, 0.0, max_cargo_mass_kg)
	mass = empty_mass_kg + cargo_mass_kg
