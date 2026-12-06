class_name CrashFx
extends Node3D
## Crash effects for a whole race, added once under the race root before the
## cars. It listens to every car's DamageModel impacts and fires pooled
## long-lived particle emitters at the impact point: sparks for scrapes and
## hits against walls or cars, glass shards when glass breaks, and smoke from
## the engine end of badly damaged cars. It also keeps the detached parts: at
## most MAX_DEBRIS, frozen once at rest, removed after DEBRIS_LIFETIME.

const GROUP := "crash_fx"
const MAX_DEBRIS := 24
const DEBRIS_LIFETIME := 60.0
const REST_TIME := 0.5  ## a part must lie still this long before it is frozen
const REST_SPEED := 0.25  ## m/s and rad/s under which a part counts as still
const SMOKE_DAMAGE := 60.0
const SMOKE_INTERVAL := 0.12  ## seconds between smoke puffs per car
const EMIT_FLAGS := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY

var sparks: GPUParticles3D
var glass: GPUParticles3D
var smoke: GPUParticles3D
var debris: Array[RigidBody3D] = []
## Particles fired so far, per effect; smoke runs read these.
var emitted := {"sparks": 0, "glass": 0, "smoke": 0}
var _debris_age: Array[float] = []
var _debris_still: Array[float] = []
var _models: Array[DamageModel] = []
var _smoke_timer := 0.0


static func find(tree: SceneTree) -> CrashFx:
	return tree.get_first_node_in_group(GROUP) as CrashFx if tree else null


## Car-local Z of the engine end: rear (+Z) for cars with most weight behind
## the middle, the nose (-Z) otherwise.
static func engine_end_z(front_weight: float, half_length: float) -> float:
	return half_length if front_weight < 0.5 else -half_length


func _ready() -> void:
	name = "CrashFx"
	add_to_group(GROUP)
	sparks = _emitter(384, 0.45, Vector3(0, -12, 0), 0.07, Color(1.0, 0.75, 0.3), 6.0, false)
	glass = _emitter(192, 1.4, Vector3(0, -9.8, 0), 0.06, Color(0.8, 0.88, 0.95), 1.2, false)
	smoke = _emitter(256, 2.5, Vector3(0, 1.5, 0), 0.8, Color(0.2, 0.2, 0.2, 0.7), 0.0, true)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is DamageModel:
		var dm := n as DamageModel
		_models.append(dm)
		dm.impact.connect(_on_impact.bind(dm))


func _on_impact(pos: Vector3, normal: Vector3, _dv: float, tangential: float, other: Object, kind: String, dm: DamageModel) -> void:
	match kind:
		DamageModel.KIND_SCRAPE, DamageModel.KIND_HIT, DamageModel.KIND_HEAVY:
			if other is StaticBody3D or DamageModel.of(other as Node) != null:
				# Sparks fly off backwards along the slide and away from the surface.
				var car := dm.get_parent() as RigidBody3D
				var slide := car.linear_velocity - normal * car.linear_velocity.dot(normal) if car else Vector3.ZERO
				var dir := (normal * 0.5 + Vector3.UP * 0.3 - slide.normalized()).normalized()
				var count := 6 + int(tangential * 0.8) if kind == DamageModel.KIND_SCRAPE else (16 if kind == DamageModel.KIND_HIT else 32)
				_burst(sparks, "sparks", pos, dir, mini(count, 32), 3.0, 4.0 + tangential * 0.5, 0.45)
		DamageModel.KIND_GLASS:
			# Part meshes sit at the car origin, so the glass is where its mesh bounds are.
			var g := dm.get_parent().find_child("glass", true, false) as MeshInstance3D if dm.get_parent() else null
			var at := g.global_transform * g.get_aabb().get_center() if g and g.mesh else pos
			_burst(glass, "glass", at, Vector3.UP, 48, 1.5, 4.5, 0.9)


## Fires `count` particles from `pos`, spread around `dir`.
func _burst(e: GPUParticles3D, key: String, pos: Vector3, dir: Vector3, count: int, speed_min: float, speed_max: float, spread: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, pos)
	for i in count:
		var v := (dir + Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)) * spread).normalized()
		e.emit_particle(xf, v * randf_range(speed_min, speed_max), Color.WHITE, Color.WHITE, EMIT_FLAGS)
	emitted[key] += count


func add_debris(body: RigidBody3D) -> void:
	debris.append(body)
	_debris_age.append(0.0)
	_debris_still.append(0.0)
	if debris.size() > MAX_DEBRIS:
		_remove_debris(0)


func _remove_debris(i: int) -> void:
	if is_instance_valid(debris[i]):
		debris[i].queue_free()
	debris.remove_at(i)
	_debris_age.remove_at(i)
	_debris_still.remove_at(i)


func _physics_process(delta: float) -> void:
	for i in range(debris.size() - 1, -1, -1):
		var b := debris[i]
		_debris_age[i] += delta
		if not is_instance_valid(b) or _debris_age[i] >= DEBRIS_LIFETIME:
			_remove_debris(i)
			continue
		if b.freeze:
			continue
		var still := b.linear_velocity.length() < REST_SPEED and b.angular_velocity.length() < REST_SPEED
		_debris_still[i] = _debris_still[i] + delta if still else 0.0
		if _debris_still[i] >= REST_TIME:
			# Frozen parts are scenery: cars pass through instead of hitting a fixed block.
			b.freeze = true
			b.collision_layer = 0
			b.collision_mask = 0
	_smoke_timer += delta
	if _smoke_timer < SMOKE_INTERVAL:
		return
	_smoke_timer = 0.0
	for i in range(_models.size() - 1, -1, -1):
		var dm := _models[i]
		if not is_instance_valid(dm):
			_models.remove_at(i)
			continue
		var car := dm.get_parent() as Node3D
		if dm.damage <= SMOKE_DAMAGE or car == null or not car.is_inside_tree():
			continue
		var fw = car.get("front_weight_distribution")
		var local := Vector3(0, 0.8, engine_end_z(float(fw) if fw != null else 0.5, 1.9))
		var v: Vector3 = car.linear_velocity * 0.3 if car is RigidBody3D else Vector3.ZERO
		var drift := Vector3(randf_range(-0.4, 0.4), randf_range(0.9, 1.5), randf_range(-0.4, 0.4))
		smoke.emit_particle(Transform3D(Basis.IDENTITY, car.global_transform * local), v + drift,
			Color.WHITE, Color.WHITE, EMIT_FLAGS)
		emitted["smoke"] += 1


func _emitter(amount: int, lifetime: float, gravity: Vector3, size: float, color: Color, glow: float, grows: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emitting = false  # only emit_particle() spawns particles (a zero amount_ratio would block it too)
	p.visibility_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	var pm := ParticleProcessMaterial.new()
	pm.gravity = gravity
	pm.damping_min = 0.5 if not grows else 0.8
	pm.damping_max = pm.damping_min
	if grows:
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.4))
		curve.add_point(Vector2(1, 2.5))
		var ct := CurveTexture.new()
		ct.curve = curve
		pm.scale_curve = ct
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture1D.new()
		gt.gradient = fade
		pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = _soft_dot()
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	if color.a >= 1.0 and glow == 0.0:
		mat.metallic = 0.8
		mat.roughness = 0.1
	quad.material = mat
	p.draw_pass_1 = quad
	add_child(p)
	return p


## Round puff that fades to transparent at its edge.
func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	return tex
