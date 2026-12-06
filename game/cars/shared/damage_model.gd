class_name DamageModel
extends Node
## Crash damage for one car: reads contacts from the physics state each
## step, turns hard hits into dents (in a per-car shader), damage points,
## lost bumpers, shattered glass, and less engine power and steering.
## A car at 100 damage is wrecked.

signal hit(by: Node, strength: float, damage_added: float)
## Every contact with something other than driveable ground: walls, cars,
## loose parts. `kind` is one of the KIND_* values; effects and sounds pick by it.
signal impact(world_pos: Vector3, normal: Vector3, dv: float, tangential_speed: float, other: Object, kind: String)
signal wrecked_changed(is_wrecked: bool)
signal part_detached(part_name: String)

const MAX_IMPACTS := 32
const TAP_DV := 3.0  ## m/s along the contact normal below which nothing happens
const DAMAGE_PER_DV := 2.6  ## damage points per m/s above the tap threshold
const BUMPER_DAMAGE := 18.0  ## damage in one area before its bumper falls off
const GLASS_DAMAGE := 55.0
const MIN_POWER := 0.35
const MIN_STEER := 0.6
const HIT_DV := 7.0  ## normal m/s from which a contact is a hit rather than a tap
const HEAVY_DV := 12.0  ## normal m/s from which a contact is a heavy hit
const SCRAPE_SPEED := 4.0  ## sliding m/s from which a light contact is a scrape
const IMPACT_INTERVAL := 0.05  ## one impact per car per window (20 a second) unless a stronger kind comes
const DEBRIS_LIFETIME := 60.0  ## used when no CrashFx pool is in the scene
const DEBRIS_SOURCE_META := "debris_of"  ## on a detached part: the car it came from
const KIND_SCRAPE := "scrape"
const KIND_TAP := "tap"
const KIND_HIT := "hit"
const KIND_HEAVY := "heavy"
const KIND_GLASS := "glass"
const KIND_RANK := {KIND_SCRAPE: 0, KIND_TAP: 1, KIND_HIT: 2, KIND_HEAVY: 3, KIND_GLASS: 4}
const IMMUNE_META := "damage_immune_until"  ## milliseconds of physics time left without damage
const IMMUNE_MS := 2000  ## grace after GO and after a reset
const DENT_SHADER := preload("res://cars/shared/dent.gdshader")
const DENT_PARTS := ["body", "bumper_front", "bumper_rear", "glass", "lights_front", "lights_rear", "trim"]
const PANEL_PARTS := ["body", "bumper_front", "bumper_rear"]
const DENT_MAX_DEPTH := 0.25  ## m; deepest a dent gets on body panels, however often it is hit
const TRIM_MAX_DEPTH := 0.16  ## m; the same for glass, lights and trim
const DENT_MAX_RADIUS := 0.85  ## m
const DENT_WIDEN := 0.05  ## m added to a dent's radius when another hit joins it
const BENT_WHEEL_REACH := 0.6  ## m from a front hub within which a heavy hit bends that wheel
const BENT_TOE := 0.015  ## rad a bent wheel points off line, toward its own side
const BENT_CAMBER := 0.12  ## rad a bent wheel visibly leans
const UPRIGHT_OFF_TIME := 3.0  ## s without the airborne upright assist after a heavy hit
const UPRIGHT_KEYS := ["stability_upright_spring", "stability_upright_damping"]

var damage := 0.0
## Multiplies damage from every hit (the derby uses more than races).
var damage_scale := 1.0
var wrecked := false
var front_damage := 0.0
var rear_damage := 0.0
var impact_points: Array[Vector4] = []  ## car-local position + radius
var impact_dirs: Array[Vector4] = []  ## car-local push direction + depth
## Radians the bent front wheels steer the car on their own; positive pulls left.
var steer_bias := 0.0
var _prev_velocity := Vector3.ZERO
var _materials: Array[ShaderMaterial] = []
var _detached := {}
var glass_broken := false
var _glass: MeshInstance3D
var _since_impact := INF  ## physics seconds since the last emitted impact
var _last_rank := -1
var _bent := {}  ## front wheel property name -> true once bent
var _upright_base := {}  ## the car's own upright spring and damping
var _upright_off_t := 0.0  ## seconds left without the upright assist

@onready var car: RigidBody3D = get_parent()


static func of(c: Node) -> DamageModel:
	return c.get_node_or_null("DamageModel") as DamageModel if c else null


## No damage for the next `ms` milliseconds of physics time; a negative value means until
## further notice. Physics time, so slow motion does not shorten the grace.
static func grant_immunity(c: Node, ms: int = IMMUNE_MS) -> void:
	c.set_meta(IMMUNE_META, float(1 << 50) if ms < 0 else float(ms))


static func is_immune(c: Node) -> bool:
	return float(c.get_meta(IMMUNE_META, 0.0)) > 0.0


static func is_wrecked(c: Node) -> bool:
	var d := of(c)
	return d != null and d.wrecked


## Impact kind for a contact: `dv` is the velocity change along the normal,
## `tangential` the sliding speed, `part_hit` "glass" when the contact breaks
## intact glass. Returns "" for contacts too light to report.
static func classify(dv: float, tangential: float, part_hit: String = "") -> String:
	if dv >= TAP_DV:
		if part_hit == "glass":
			return KIND_GLASS
		if dv >= HEAVY_DV:
			return KIND_HEAVY
		return KIND_HIT if dv >= HIT_DV else KIND_TAP
	return KIND_SCRAPE if tangential >= SCRAPE_SPEED else ""


## Damage points for a velocity change along the contact normal.
static func damage_for_dv(dv: float) -> float:
	return maxf(dv - TAP_DV, 0.0) * DAMAGE_PER_DV


## Dent depth (m) and radius (m) for a velocity change.
static func dent_for_dv(dv: float) -> Vector2:
	var over := maxf(dv - TAP_DV, 0.0)
	return Vector2(clampf(0.015 + over * 0.009, 0.0, DENT_MAX_DEPTH), clampf(0.35 + over * 0.03, 0.35, DENT_MAX_RADIUS))


## Engine power multiplier for a damage level.
static func power_for(dmg: float) -> float:
	return lerpf(1.0, MIN_POWER, clampf(dmg / 100.0, 0.0, 1.0))


static func steer_for(dmg: float) -> float:
	return lerpf(1.0, MIN_STEER, clampf(dmg / 100.0, 0.0, 1.0))


## True when a contact should be ignored: the car's wheels resting on or landing on
## driveable ground (road, kerbs, run-off). A car landing on its roof is an impact.
static func is_ground_contact(normal: Vector3, collider: Object, car_up: Vector3 = Vector3.UP) -> bool:
	if normal.dot(Vector3.UP) <= 0.7 or car_up.dot(Vector3.UP) < 0.0 or not (collider is Node):
		return false
	for g in RaceUtil.GROUND_GROUPS:
		if (collider as Node).is_in_group(g):
			return true
	return false


func _ready() -> void:
	if car == null:
		return
	HandlingComposer.of(car)  # captures the base values before any damage
	for key in UPRIGHT_KEYS:
		var v = car.get(key)
		if v != null:
			_upright_base[key] = float(v)
	_glass = car.find_child("glass", true, false) as MeshInstance3D
	_setup_materials()


func _setup_materials() -> void:
	for mi in _find_meshes(car):
		if not _is_dent_part(mi):
			continue
		var to_car: Transform3D = car.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var src: Material = mi.get_active_material(s)
			var mat := ShaderMaterial.new()
			mat.shader = DENT_SHADER
			if src is BaseMaterial3D:
				mat.set_shader_parameter("albedo", src.albedo_color)
				if src.albedo_texture:
					mat.set_shader_parameter("albedo_texture", src.albedo_texture)
				mat.set_shader_parameter("metallic", src.metallic)
				mat.set_shader_parameter("roughness", src.roughness)
				if src.emission_enabled:
					mat.set_shader_parameter("emission", src.emission)
					mat.set_shader_parameter("emission_energy", src.emission_energy_multiplier)
			mat.set_shader_parameter("to_car", Projection(to_car))
			mat.set_shader_parameter("max_depth", DENT_MAX_DEPTH if _is_panel(mi) else TRIM_MAX_DEPTH)
			mi.set_surface_override_material(s, mat)
			_materials.append(mat)


func _is_dent_part(mi: MeshInstance3D) -> bool:
	var n := String(mi.name).to_lower()
	if n.begins_with("wheel") or n.contains("tyre") or n.contains("tire") or n.contains("rim"):
		return false
	for p in DENT_PARTS:
		if n.begins_with(p):
			return true
	# Unknown car models (like the demo car): dent everything except wheels.
	return not _has_named_parts()


func _is_panel(mi: MeshInstance3D) -> bool:
	if not _has_named_parts():
		return true
	var n := String(mi.name).to_lower()
	for p in PANEL_PARTS:
		if n.begins_with(p):
			return true
	return false


func _has_named_parts() -> bool:
	return car.find_child("body", true, false) != null and car.find_child("wheel_fl", true, false) != null


func _find_meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh:
			out.append(c)
		if not (c is RigidBody3D):
			out.append_array(_find_meshes(c))
	return out


func _physics_process(delta: float) -> void:
	if car == null:
		return
	_since_impact += delta
	if _upright_off_t > 0.0:
		_upright_off_t -= delta
		if _upright_off_t <= 0.0 and not wrecked:
			_set_upright(true)
	var v := car.linear_velocity
	var dv_vec := v - _prev_velocity
	_prev_velocity = v
	if is_immune(car):
		car.set_meta(IMMUNE_META, float(car.get_meta(IMMUNE_META)) - delta * 1000.0)
		return
	var state := PhysicsServer3D.body_get_direct_state(car.get_rid())
	if state == null or state.get_contact_count() == 0:
		return
	# The hardest contact this step; when none reaches a tap, the fastest-sliding one.
	var best_dv := 0.0
	var hard_i := -1
	var best_slide := 0.0
	var slide_i := -1
	var slides := PackedFloat32Array()
	slides.resize(state.get_contact_count())
	var up := car.global_transform.basis.y
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)  # world-space normal pointing at this car
		if is_ground_contact(n, state.get_contact_collider_object(i), up):
			continue
		var rel := state.get_contact_local_velocity_at_position(i) - state.get_contact_collider_velocity_at_position(i)
		slides[i] = (rel - n * rel.dot(n)).length()
		var along := absf(dv_vec.dot(n))
		if along > best_dv:
			best_dv = along
			hard_i = i
		if slides[i] > best_slide:
			best_slide = slides[i]
			slide_i = i
	var i := hard_i if best_dv >= TAP_DV or slide_i < 0 else slide_i
	if i < 0:
		return
	# Contact positions are reported in world space (relative to the world origin).
	var n := state.get_contact_local_normal(i)
	handle_contact(state.get_contact_local_position(i), n, absf(dv_vec.dot(n)), slides[i],
		state.get_contact_collider_object(i))


## One contact this step: reports it as an impact (at most one per
## IMPACT_INTERVAL, unless a stronger kind arrives) and applies its damage.
## Returns the kind reported, or "" when the contact is ground, too light or held back.
func handle_contact(world_pos: Vector3, normal: Vector3, dv: float, tangential: float, other: Object) -> String:
	if is_ground_contact(normal, other, car.global_transform.basis.y):
		return ""
	var breaks_glass := _breaks_glass(world_pos, dv)
	var kind := classify(dv, tangential, "glass" if breaks_glass else "")
	if kind == "":
		return ""
	var rank: int = KIND_RANK[kind]
	var reported := ""
	if _since_impact >= IMPACT_INTERVAL or rank > _last_rank:
		_since_impact = 0.0
		_last_rank = rank
		reported = kind
		impact.emit(world_pos, normal, dv, tangential, other, kind)
	if dv >= TAP_DV:
		apply_impact(world_pos, normal, dv, other)
		if breaks_glass and not glass_broken:
			_shatter_glass()
	return reported


## True when a contact this hard breaks the still intact glass: a hit on the
## glass itself, or the damage it adds reaching the glass threshold.
func _breaks_glass(world_pos: Vector3, dv: float) -> bool:
	if glass_broken or wrecked or _glass == null or dv < TAP_DV:
		return false
	if damage + damage_for_dv(dv) * damage_scale >= GLASS_DAMAGE:
		return true
	if dv < HIT_DV:
		return false
	var to_glass := _glass.global_transform.affine_inverse() * world_pos
	return _glass.get_aabb().grow(0.15).has_point(to_glass)


## Records one impact: dent, damage and its effects.
func apply_impact(world_pos: Vector3, normal: Vector3, dv: float, by: Object = null) -> void:
	var added := damage_for_dv(dv) * damage_scale
	if added <= 0.0 or wrecked:
		return
	var inv := car.global_transform.affine_inverse()
	var local_pos := inv * world_pos
	var local_dir := (inv.basis * normal).normalized()
	var dent := dent_for_dv(dv)
	_add_impact(Vector4(local_pos.x, local_pos.y, local_pos.z, dent.y), Vector4(local_dir.x, local_dir.y, local_dir.z, dent.x))
	damage = minf(damage + added, 100.0)
	if local_pos.z < 0.0:  # cars face -Z
		front_damage += added
	else:
		rear_damage += added
	_apply_handling()
	if dv >= HEAVY_DV:
		_upright_off_t = UPRIGHT_OFF_TIME
		_set_upright(false)
		_bend_wheel_near(local_pos)
	_check_parts()
	hit.emit(by, dv * car.mass, added)
	if damage >= 100.0:
		wrecked = true
		_apply_handling()
		_set_upright(false)
		wrecked_changed.emit(true)


## A hit within one radius of an existing dent deepens and widens that dent;
## a hit elsewhere takes a free slot, or replaces the shallowest dent once all
## are used (if it is deeper).
func _add_impact(point: Vector4, dir: Vector4) -> void:
	var p := Vector3(point.x, point.y, point.z)
	var near := -1
	var near_d := INF
	for i in impact_points.size():
		var o := impact_points[i]
		var d := p.distance_to(Vector3(o.x, o.y, o.z))
		if d <= o.w and d < near_d:
			near = i
			near_d = d
	if near >= 0:
		var op := impact_points[near]
		var od := impact_dirs[near]
		var weight := od.w + dir.w
		var c := (Vector3(op.x, op.y, op.z) * od.w + p * dir.w) / weight
		var n := Vector3(od.x, od.y, od.z) * od.w + Vector3(dir.x, dir.y, dir.z) * dir.w
		n = n.normalized() if n.length_squared() > 0.0 else Vector3(od.x, od.y, od.z)
		impact_points[near] = Vector4(c.x, c.y, c.z, minf(maxf(op.w, point.w) + DENT_WIDEN, DENT_MAX_RADIUS))
		impact_dirs[near] = Vector4(n.x, n.y, n.z, minf(od.w + dir.w, DENT_MAX_DEPTH))
	elif impact_points.size() < MAX_IMPACTS:
		impact_points.append(point)
		impact_dirs.append(dir)
	else:
		var shallowest := 0
		for i in impact_dirs.size():
			if impact_dirs[i].w < impact_dirs[shallowest].w:
				shallowest = i
		if dir.w <= impact_dirs[shallowest].w:
			return
		impact_points[shallowest] = point
		impact_dirs[shallowest] = dir
	for m in _materials:
		m.set_shader_parameter("impact_count", impact_points.size())
		m.set_shader_parameter("impacts", impact_points)
		m.set_shader_parameter("dirs", impact_dirs)
		m.set_shader_parameter("scratch", damage / 100.0)


## Turns the airborne upright assist off (so a heavy hit can roll the car) or
## back to the car's own values.
func _set_upright(on: bool) -> void:
	for key in _upright_base:
		car.set(key, _upright_base[key] if on else 0.0)


## A heavy hit near a front hub knocks that wheel out of line once: it points
## off toward its own side, which pulls the car for every driver, and leans.
func _bend_wheel_near(local_pos: Vector3) -> void:
	for prop in ["front_left_wheel", "front_right_wheel"]:
		var w = car.get(prop)
		if not (w is Wheel) or _bent.has(prop):
			continue
		var hub: Vector3 = car.to_local(w.wheel_node.global_position) if w.wheel_node else w.position
		if local_pos.distance_to(hub) > BENT_WHEEL_REACH:
			continue
		var side := 1.0 if prop == "front_left_wheel" else -1.0
		_bent[prop] = true
		w.toe += side * BENT_TOE
		steer_bias += side * BENT_TOE
		if w.wheel_node:
			w.wheel_node.rotation.z = -side * BENT_CAMBER


func _apply_handling() -> void:
	var hc := HandlingComposer.of(car)
	hc.set_factor("max_torque", "damage", 0.0 if wrecked else power_for(damage))
	hc.set_factor("max_steering_angle", "damage", steer_for(damage))
	if wrecked:
		car.set("throttle_input", 0.0)


func _check_parts() -> void:
	if front_damage >= BUMPER_DAMAGE:
		_detach("bumper_front")
	if rear_damage >= BUMPER_DAMAGE:
		_detach("bumper_rear")
	if damage >= GLASS_DAMAGE and not glass_broken:
		_shatter_glass()


func _detach(part_name: String) -> void:
	if _detached.has(part_name):
		return
	_detached[part_name] = true
	var mi := car.find_child(part_name, true, false) as MeshInstance3D
	if mi == null:
		return
	call_deferred("_spawn_debris", mi)
	part_detached.emit(part_name)


func _spawn_debris(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi):
		return
	var xf := mi.global_transform
	var body := RigidBody3D.new()
	body.mass = 12.0
	body.collision_layer = RaceUtil.WORLD_LAYER
	body.collision_mask = RaceUtil.WORLD_LAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var aabb := mi.get_aabb()
	box.size = aabb.size.max(Vector3(0.05, 0.05, 0.05))
	shape.shape = box
	shape.position = aabb.get_center()
	body.add_child(shape)
	var parent := car.get_parent()
	mi.get_parent().remove_child(mi)
	body.add_child(mi)
	mi.transform = Transform3D.IDENTITY
	parent.add_child(body)
	body.global_transform = xf
	body.linear_velocity = car.linear_velocity * 0.8 + Vector3.UP * 2.0
	body.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
	body.add_collision_exception_with(car)
	body.set_meta(DEBRIS_SOURCE_META, car)
	var fx := CrashFx.find(get_tree())
	if fx:
		fx.add_debris(body)
	else:
		get_tree().create_timer(DEBRIS_LIFETIME, true, true).timeout.connect(body.queue_free)


func _shatter_glass() -> void:
	glass_broken = true
	var glass := car.find_child("glass", true, false) as MeshInstance3D
	if glass == null:
		return
	for s in glass.mesh.get_surface_count():
		var m := glass.get_surface_override_material(s)
		if m is ShaderMaterial:
			m.set_shader_parameter("albedo", Color(0.75, 0.78, 0.8))
			m.set_shader_parameter("roughness", 0.9)
