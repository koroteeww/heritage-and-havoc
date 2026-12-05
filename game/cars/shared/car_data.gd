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
