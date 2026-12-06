class_name CarData
extends Resource
## What one drivable car is: identity, era, handling numbers and paint.
## Cars built on CarBase apply mass, power, grip and paint from this resource when they spawn.

@export var id := ""
@export var display_name := ""
@export var era_year := 1960
## Scene with the car's root RigidBody3D (a GEVP Vehicle).
@export_file("*.tscn") var scene_path := ""
## Kilograms.
@export var mass := 1200.0
## Multiplies the scene's engine torque.
@export var power_scale := 1.0
## Multiplies tyre friction on every surface.
@export var grip := 1.0
## Flat-out speed on a level straight; the car smoke test checks the tuned car reaches it.
@export var top_speed_kmh := 200.0
## Body colours; the first is the default, the rest are for duplicate cars in a race.
@export var paint_colors := PackedColorArray([Color.WHITE])
## One line for the car select screen.
@export var description := ""
## Shown on the car select screen.
@export var power_hp := 150

## Keyboard steer lock left at 200 km/h when a car sets none; tuned cars use 0.05-0.08.
const DEFAULT_STEER_LOCK := 0.06

@export_group("Handling")
## Vehicle properties to override for this car, by name (for example
## "inertia_multiplier": 1.6 or "rear_toe": 0.02). Unknown names are ignored with a warning.
@export var tuning := {}
## Share of the full steering lock left at 200 km/h when steering with keys.
@export_range(0.05, 1.0) var steer_lock_at_speed := DEFAULT_STEER_LOCK
## Multiplies the vehicle's airborne "stay upright" torque; 0 lets the car roll freely.
@export_range(0.0, 2.0) var upright_assist := 1.0
