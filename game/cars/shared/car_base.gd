class_name CarBase
extends Vehicle
## A car built from a generated model on top of the GEVP vehicle.
##
## The model (an imported GLB) carries wheel nodes wheel_fl, wheel_fr, wheel_rl and wheel_rr with
## their pivots at the hub centres. The nose faces -Z, so the car's left side is -X and _fl/_rl
## sit at x < 0. On ready each wheel mesh is moved under a GEVP Wheel ray (a direct child of this
## body, so the ray ignores our own hull) that spins it and follows the suspension.
##
## The centre of mass is set by GEVP from the wheel positions and front_weight_distribution, in
## custom mode, so losing body parts later does not move it.

const WHEEL_SLOTS := {
	"wheel_fl": "front_left_wheel",
	"wheel_fr": "front_right_wheel",
	"wheel_rl": "rear_left_wheel",
	"wheel_rr": "rear_right_wheel",
}

@export var data: CarData
## Index into data.paint_colors.
@export var paint_index := 0
## The imported model scene instance.
@export var model: Node3D


func _ready() -> void:
	_apply_data()
	_attach_wheels()
	super._ready()
	contact_monitor = true
	max_contacts_reported = 8
	# The project default linear damping (0.1/s) would cap top speed far below the car's spec;
	# GEVP models air drag and rolling resistance itself.
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0


func _apply_data() -> void:
	vehicle_mass = data.mass
	max_torque *= data.power_scale
	coefficient_of_friction = coefficient_of_friction.duplicate()
	for surface in coefficient_of_friction:
		coefficient_of_friction[surface] *= data.grip
	for key in data.tuning:
		if get(key) == null:
			push_warning("%s: unknown tuning key %s" % [data.id, key])
		else:
			set(key, data.tuning[key])
	stability_upright_spring *= data.upright_assist
	stability_upright_damping *= data.upright_assist
	paint(data.paint_colors[paint_index])


## Gives this car its own copy of the paint material in the given colour.
func paint(color: Color) -> void:
	var body := model.find_child("body", true, false) as MeshInstance3D
	for i in body.mesh.get_surface_count():
		var source := body.mesh.surface_get_material(i) as StandardMaterial3D
		if source and source.resource_name == "paint":
			var own := source.duplicate() as StandardMaterial3D
			own.albedo_color = color
			body.set_surface_override_material(i, own)


func _attach_wheels() -> void:
	var to_local := global_transform.affine_inverse()
	for mesh_name in WHEEL_SLOTS:
		var mesh := model.find_child(mesh_name, true, false) as Node3D
		var hub: Transform3D = to_local * mesh.global_transform
		var front: bool = mesh_name.begins_with("wheel_f")
		var spring := front_spring_length if front else rear_spring_length
		var resting := front_resting_ratio if front else rear_resting_ratio
		var ray := Wheel.new()
		ray.name = WHEEL_SLOTS[mesh_name].to_pascal_case()
		# The wheel hangs spring * (1 - resting) below the ray at rest, so it rests at the modelled hub.
		ray.position = hub.origin + Vector3.UP * spring * (1.0 - resting)
		var spin := Node3D.new()
		spin.name = "Spin"
		ray.add_child(spin)
		ray.wheel_node = spin
		add_child(ray)
		mesh.get_parent().remove_child(mesh)
		spin.add_child(mesh)
		mesh.transform = Transform3D(hub.basis, Vector3.ZERO)
		set(WHEEL_SLOTS[mesh_name], ray)
