extends Node3D

@onready var visual_pivot: Node3D = $VisualPivot
@onready var bullet_tip: MeshInstance3D = $VisualPivot/BulletTip
@onready var bullet_body: MeshInstance3D = $VisualPivot/BulletBody
@onready var bullet_casing: MeshInstance3D = $VisualPivot/BulletCasing
@onready var aura_trail: MeshInstance3D = $VisualPivot/AuraTrail
@onready var seal_halo: MeshInstance3D = $VisualPivot/SealHalo

var _direction: Vector3 = Vector3.RIGHT
var _speed: float = 18.0
var _damage: float = 19.0
var _is_crit: bool = false
var _pierce_left: int = 1
var _lifetime: float = 1.45
var _hit_radius: float = 0.65
var _hit_ids: Dictionary = {}
var _released: bool = false
var _spin_time: float = 0.0

var _tip_mat: StandardMaterial3D
var _body_mat: StandardMaterial3D
var _casing_mat: StandardMaterial3D
var _trail_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D
var _orig_tip_mesh: Mesh
var _orig_tip_transform: Transform3D = Transform3D.IDENTITY
var _talisman_mat: StandardMaterial3D
var _active_weapon_id: StringName = &"ofuda_barrage"
var _homing_strength: float = 0.0
var _wisp_phase: float = 0.0
static var _ofuda_talisman_trail_mesh: ArrayMesh = null
static var _lantern_wisp_mesh: ArrayMesh = null
static var _astral_star_mesh: ArrayMesh = null
static var _shared_talisman_mat: StandardMaterial3D = null
static var _shared_style_mats: Dictionary = {}
static var _base_tip_mat: StandardMaterial3D = null
static var _base_body_mat: StandardMaterial3D = null
static var _base_casing_mat: StandardMaterial3D = null
static var _base_trail_mat: StandardMaterial3D = null
static var _base_halo_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_unique_materials()


static func _get_ofuda_talisman_trail_mesh() -> ArrayMesh:
	if _ofuda_talisman_trail_mesh != null:
		return _ofuda_talisman_trail_mesh
	# Single 1-DC ArrayMesh: glowing silver-blue ofuda bullet head + 3 fluttering crimson-white paper seal talismans trailing behind!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1) Glowing consecrated bullet spearhead (front +Z)
	var c_core := Color(0.95, 0.99, 1.0, 1.0)
	var c_blue := Color(0.38, 0.88, 1.0, 0.95)
	var p_tip := Vector3(0.0, 0.0, 0.42)
	var p_l := Vector3(-0.14, 0.02, 0.08)
	var p_r := Vector3( 0.14, 0.02, 0.08)
	var p_u := Vector3(0.0, 0.12, 0.10)
	var p_b := Vector3(0.0, 0.0, -0.14)
	# Top & side facets
	st.set_color(c_core); st.add_vertex(p_tip); st.set_color(c_blue); st.add_vertex(p_l); st.set_color(c_blue); st.add_vertex(p_r)
	st.set_color(c_core); st.add_vertex(p_tip); st.set_color(c_core); st.add_vertex(p_u); st.set_color(c_blue); st.add_vertex(p_r)
	st.set_color(c_core); st.add_vertex(p_tip); st.set_color(c_blue); st.add_vertex(p_l); st.set_color(c_core); st.add_vertex(p_u)
	st.set_color(c_blue); st.add_vertex(p_l); st.set_color(c_blue); st.add_vertex(p_b); st.set_color(c_blue); st.add_vertex(p_r)

	# 2) 3 Fluttering paper ofuda talisman slips trailing horizontally behind (-Z) along flight axis with red seal bands (0 extra nodes, 0 extra DC!)
	var slips := [
		[-0.14, 0.03, -0.28,  0.12,  0.11, 0.24],
		[ 0.14, 0.06, -0.60, -0.14,  0.10, 0.22],
		[-0.10, 0.02, -0.92,  0.16,  0.09, 0.20],
	]
	for sp in slips:
		var sx: float = float(sp[0])
		var sy: float = float(sp[1])
		var sz: float = float(sp[2])
		var tilt: float = float(sp[3])
		var hw: float = float(sp[4])
		var hl: float = float(sp[5])
		var paper_c := Color(0.98, 0.94, 0.86, 0.96)
		var red_c := Color(0.96, 0.26, 0.38, 0.98)
		var a := Vector3(sx - hw, sy + tilt * 0.25, sz + hl)
		var b := Vector3(sx + hw, sy - tilt * 0.25, sz + hl)
		var c := Vector3(sx + hw * 0.9, sy - tilt * 0.45, sz - hl)
		var d := Vector3(sx - hw * 0.9, sy + tilt * 0.45, sz - hl)
		st.set_color(paper_c); st.add_vertex(a); st.set_color(paper_c); st.add_vertex(b); st.set_color(paper_c); st.add_vertex(c)
		st.set_color(paper_c); st.add_vertex(a); st.set_color(paper_c); st.add_vertex(c); st.set_color(paper_c); st.add_vertex(d)
		# Red seal calligraphy bar down center of each paper slip
		var ra := Vector3(sx - hw * 0.32, sy + 0.015, sz + hl * 0.65)
		var rb := Vector3(sx + hw * 0.32, sy + 0.015, sz + hl * 0.65)
		var rc := Vector3(sx + hw * 0.28, sy + 0.015, sz - hl * 0.65)
		var rd := Vector3(sx - hw * 0.28, sy + 0.015, sz - hl * 0.65)
		st.set_color(red_c); st.add_vertex(ra); st.set_color(red_c); st.add_vertex(rb); st.set_color(red_c); st.add_vertex(rc)
		st.set_color(red_c); st.add_vertex(ra); st.set_color(red_c); st.add_vertex(rc); st.set_color(red_c); st.add_vertex(rd)

	_ofuda_talisman_trail_mesh = st.commit()
	return _ofuda_talisman_trail_mesh


static func _get_lantern_wisp_mesh() -> ArrayMesh:
	if _lantern_wisp_mesh != null:
		return _lantern_wisp_mesh
	# Single 1-DC winding spirit flame orb + ethereal cyan-teal ribbon tail (+Z forward, -Z tail)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_core := Color(0.92, 1.0, 1.0, 0.98)
	var c_mid := Color(0.32, 0.88, 1.0, 0.92)
	var c_tail := Color(0.18, 0.54, 0.96, 0.22)
	# Octahedral ghostly wisp head
	var f := Vector3(0.0, 0.0, 0.34)
	var b := Vector3(0.0, 0.0, -0.22)
	var l := Vector3(-0.18, 0.0, 0.06)
	var r := Vector3( 0.18, 0.0, 0.06)
	var u := Vector3(0.0, 0.20, 0.06)
	var d := Vector3(0.0, -0.14, 0.06)
	for tri in [
		[f, u, r], [f, l, u], [f, r, d], [f, d, l],
		[b, r, u], [b, u, l], [b, d, r], [b, l, d],
	]:
		st.set_color(c_core); st.add_vertex(tri[0])
		st.set_color(c_mid); st.add_vertex(tri[1])
		st.set_color(c_mid); st.add_vertex(tri[2])
	# S-curved ghostly tail ribbons behind head (-Z)
	var segs: int = 5
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var z0: float = -0.16 - t0 * 0.82
		var z1: float = -0.16 - t1 * 0.82
		var x0: float = sin(t0 * PI * 2.0) * 0.14
		var x1: float = sin(t1 * PI * 2.0) * 0.14
		var w0: float = lerpf(0.15, 0.02, t0)
		var w1: float = lerpf(0.15, 0.02, t1)
		var col0 := c_mid.lerp(c_tail, t0)
		var col1 := c_mid.lerp(c_tail, t1)
		st.set_color(col0); st.add_vertex(Vector3(x0 - w0, 0.02, z0))
		st.set_color(col0); st.add_vertex(Vector3(x0 + w0, 0.02, z0))
		st.set_color(col1); st.add_vertex(Vector3(x1 + w1, 0.04, z1))
		st.set_color(col0); st.add_vertex(Vector3(x0 - w0, 0.02, z0))
		st.set_color(col1); st.add_vertex(Vector3(x1 + w1, 0.04, z1))
		st.set_color(col1); st.add_vertex(Vector3(x1 - w1, 0.04, z1))
	_lantern_wisp_mesh = st.commit()
	return _lantern_wisp_mesh


static func _get_astral_star_mesh() -> ArrayMesh:
	if _astral_star_mesh != null:
		return _astral_star_mesh
	# Single 1-DC 4-point violet-gold astral star + stardust wake (+Z forward, -Z wake)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_core := Color(1.0, 0.96, 0.72, 1.0)
	var c_vio := Color(0.74, 0.42, 1.0, 0.95)
	var c_wake := Color(0.54, 0.28, 0.92, 0.18)
	var center := Vector3(0.0, 0.04, 0.06)
	var pts: Array[Vector3] = [
		Vector3(0.0, 0.04, 0.42),
		Vector3(0.28, 0.04, 0.06),
		Vector3(0.0, 0.04, -0.26),
		Vector3(-0.28, 0.04, 0.06),
	]
	var inner: Array[Vector3] = [
		Vector3(0.10, 0.08, 0.16),
		Vector3(0.10, 0.08, -0.04),
		Vector3(-0.10, 0.08, -0.04),
		Vector3(-0.10, 0.08, 0.16),
	]
	for i in 4:
		var p_tip: Vector3 = pts[i]
		var p_in_a: Vector3 = inner[i]
		var p_in_b: Vector3 = inner[(i + 3) % 4]
		st.set_color(c_core); st.add_vertex(center)
		st.set_color(c_vio); st.add_vertex(p_in_b)
		st.set_color(c_core); st.add_vertex(p_tip)
		st.set_color(c_core); st.add_vertex(center)
		st.set_color(c_core); st.add_vertex(p_tip)
		st.set_color(c_vio); st.add_vertex(p_in_a)
	# Twin stardust wake ribbons (-Z)
	for side in [-1.0, 1.0]:
		var sx: float = side * 0.10
		st.set_color(c_vio); st.add_vertex(Vector3(sx - 0.04, 0.03, -0.08))
		st.set_color(c_vio); st.add_vertex(Vector3(sx + 0.04, 0.03, -0.08))
		st.set_color(c_wake); st.add_vertex(Vector3(sx * 1.4, 0.02, -0.82))
	_astral_star_mesh = st.commit()
	return _astral_star_mesh


func _ensure_unique_materials() -> void:
	if _orig_tip_mesh == null and bullet_tip != null:
		_orig_tip_mesh = bullet_tip.mesh
		_orig_tip_transform = bullet_tip.transform
		if _base_tip_mat == null and bullet_tip.get_surface_override_material(0) != null:
			_base_tip_mat = bullet_tip.get_surface_override_material(0) as StandardMaterial3D
	if _base_body_mat == null and bullet_body != null and bullet_body.get_surface_override_material(0) != null:
		_base_body_mat = bullet_body.get_surface_override_material(0) as StandardMaterial3D
	if _base_casing_mat == null and bullet_casing != null and bullet_casing.get_surface_override_material(0) != null:
		_base_casing_mat = bullet_casing.get_surface_override_material(0) as StandardMaterial3D
	if _base_trail_mat == null and aura_trail != null and aura_trail.get_surface_override_material(0) != null:
		_base_trail_mat = aura_trail.get_surface_override_material(0) as StandardMaterial3D
	if _base_halo_mat == null and seal_halo != null and seal_halo.get_surface_override_material(0) != null:
		_base_halo_mat = seal_halo.get_surface_override_material(0) as StandardMaterial3D
	if _shared_talisman_mat == null:
		_shared_talisman_mat = StandardMaterial3D.new()
		_shared_talisman_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_talisman_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_talisman_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared_talisman_mat.vertex_color_use_as_albedo = true
		_shared_talisman_mat.albedo_color = Color.WHITE
	_talisman_mat = _shared_talisman_mat


func on_pool_acquire() -> void:
	_released = false
	_hit_ids.clear()
	_lifetime = 1.45
	_spin_time = 0.0


func on_pool_release() -> void:
	_released = true
	_hit_ids.clear()


func launch(dir: Vector3, speed: float, dmg: float, is_crit: bool, pierce: int, weapon_id: StringName = &"ofuda_barrage", scale_mult: float = 1.0) -> void:
	_ensure_unique_materials()
	_direction = Vector3(dir.x, 0.0, dir.z).normalized()
	if _direction.is_zero_approx():
		_direction = Vector3.RIGHT
	_speed = maxf(speed, 12.0)
	_damage = dmg
	_is_crit = is_crit
	_pierce_left = maxi(1, pierce)
	_lifetime = 0.82 if (weapon_id == &"royal_sword" or weapon_id == &"katana_iaido") else 1.45
	var sm: float = clampf(scale_mult, 0.5, 2.2)
	_hit_radius = (1.05 if weapon_id == &"royal_sword" else (1.02 if weapon_id == &"katana_iaido" else (0.72 if weapon_id == &"astral_grimoire" else 0.65))) * (0.85 + 0.15 * sm)
	_hit_ids.clear()
	_released = false
	_spin_time = 0.0

	_active_weapon_id = weapon_id
	_homing_strength = 3.2 if weapon_id == &"spirit_lanterns" else 0.0
	_wisp_phase = randf() * TAU
	_apply_weapon_style(weapon_id, is_crit)

	var is_ofuda_talisman: bool = (weapon_id == &"ofuda_barrage")
	var is_lantern_wisp: bool = (weapon_id == &"spirit_lanterns")
	var is_astral_star: bool = (weapon_id == &"astral_grimoire")
	var is_custom_z_mesh: bool = (is_ofuda_talisman or is_lantern_wisp or is_astral_star)
	var is_single_mesh_wave: bool = (weapon_id == &"katana_iaido" or weapon_id == &"royal_sword" or is_custom_z_mesh)
	if bullet_tip != null:
		bullet_tip.visible = true
		if is_custom_z_mesh:
			# CRITICAL: Reset BulletTip's -90deg X cylinder rotation to IDENTITY so local +Z aligns strictly with flight _direction!
			bullet_tip.transform = Transform3D.IDENTITY
			if is_ofuda_talisman:
				bullet_tip.mesh = _get_ofuda_talisman_trail_mesh()
			elif is_lantern_wisp:
				bullet_tip.mesh = _get_lantern_wisp_mesh()
			else:
				bullet_tip.mesh = _get_astral_star_mesh()
			bullet_tip.set_surface_override_material(0, _talisman_mat)
		else:
			bullet_tip.transform = _orig_tip_transform
			if _orig_tip_mesh != null:
				bullet_tip.mesh = _orig_tip_mesh
			if _tip_mat != null:
				bullet_tip.set_surface_override_material(0, _tip_mat)
	if bullet_body != null:
		bullet_body.visible = not is_single_mesh_wave
	if bullet_casing != null:
		bullet_casing.visible = not is_single_mesh_wave
	if aura_trail != null:
		aura_trail.visible = not is_single_mesh_wave
	if seal_halo != null:
		seal_halo.visible = not is_single_mesh_wave

	if visual_pivot != null:
		visual_pivot.rotation = Vector3(0.0, atan2(_direction.x, _direction.z), 0.0)
		var sc: float = (1.24 if is_crit else 1.05) * sm
		if weapon_id == &"royal_sword":
			visual_pivot.scale = Vector3(sc * 2.55, sc * 0.34, sc * 1.50)
		elif weapon_id == &"katana_iaido":
			visual_pivot.scale = Vector3(sc * 2.65, sc * 0.36, sc * 1.45)
		elif is_ofuda_talisman:
			visual_pivot.scale = Vector3(sc * 1.15, sc * 1.15, sc * 1.15)
		elif is_lantern_wisp:
			visual_pivot.scale = Vector3(sc * 1.18, sc * 1.18, sc * 1.18)
		elif is_astral_star:
			visual_pivot.scale = Vector3(sc * 1.22, sc * 1.22, sc * 1.22)
		else:
			visual_pivot.scale = Vector3(sc, sc, sc)


func _apply_weapon_style(weapon_id: StringName, is_crit: bool) -> void:
	var cache_key: String = "%s_%d" % [weapon_id, 1 if is_crit else 0]
	var cached: Dictionary
	if _shared_style_mats.has(cache_key):
		cached = _shared_style_mats[cache_key] as Dictionary
	else:
		var tip_col := Color(0.82, 0.92, 0.99, 1.0)
		var tip_emit := Color(0.30, 0.84, 1.0, 1.0)
		var body_col := Color(0.56, 0.62, 0.72, 1.0)
		var casing_col := Color(0.88, 0.67, 0.24, 1.0)
		var trail_col := Color(0.30, 0.82, 1.0, 0.65)
		var halo_col := Color(0.58, 0.88, 1.0, 0.75)

		match weapon_id:
			&"katana_iaido":
				tip_col = Color(0.94, 0.97, 1.0, 1.0)
				tip_emit = Color(0.76, 0.90, 1.0, 1.0)
				body_col = Color(0.74, 0.82, 0.94, 1.0)
				casing_col = Color(0.86, 0.76, 0.44, 1.0)
				trail_col = Color(0.78, 0.92, 1.0, 0.78)
				halo_col = Color(0.92, 0.96, 1.0, 0.86)
			&"royal_sword":
				tip_col = Color(1.0, 0.96, 0.82, 1.0)
				tip_emit = Color(1.0, 0.84, 0.36, 1.0)
				body_col = Color(0.84, 0.90, 0.98, 1.0)
				casing_col = Color(0.98, 0.80, 0.30, 1.0)
				trail_col = Color(1.0, 0.86, 0.44, 0.76)
				halo_col = Color(0.92, 0.96, 1.0, 0.84)
			&"astral_grimoire":
				tip_col = Color(0.96, 0.88, 1.0, 1.0)
				tip_emit = Color(0.76, 0.42, 1.0, 1.0)
				body_col = Color(0.46, 0.24, 0.74, 1.0)
				casing_col = Color(1.0, 0.82, 0.36, 1.0)
				trail_col = Color(0.72, 0.38, 1.0, 0.74)
				halo_col = Color(1.0, 0.86, 0.42, 0.88)
			&"eclipse_slash":
				tip_col = Color(0.95, 0.42, 0.56, 1.0)
				tip_emit = Color(0.94, 0.22, 0.42, 1.0)
				body_col = Color(0.28, 0.22, 0.34, 1.0)
				casing_col = Color(0.76, 0.32, 0.92, 1.0)
				trail_col = Color(0.88, 0.22, 0.48, 0.70)
				halo_col = Color(0.78, 0.34, 0.98, 0.80)
			&"spirit_lanterns":
				tip_col = Color(0.68, 0.95, 1.0, 1.0)
				tip_emit = Color(0.24, 0.74, 1.0, 1.0)
				body_col = Color(0.36, 0.48, 0.68, 1.0)
				casing_col = Color(0.62, 0.82, 0.96, 1.0)
				trail_col = Color(0.24, 0.72, 1.0, 0.72)
				halo_col = Color(0.42, 0.92, 1.0, 0.82)
			_:
				tip_col = Color(0.84, 0.94, 1.0, 1.0)
				tip_emit = Color(0.32, 0.86, 1.0, 1.0)
				body_col = Color(0.58, 0.64, 0.74, 1.0)
				casing_col = Color(0.90, 0.68, 0.24, 1.0)
				trail_col = Color(0.32, 0.84, 1.0, 0.66)
				halo_col = Color(0.68, 0.54, 1.0, 0.74)

		if is_crit:
			tip_emit = Color(1.0, 0.82, 0.32, 1.0)
			trail_col = Color(1.0, 0.76, 0.30, 0.78)
			halo_col = Color(1.0, 0.88, 0.44, 0.88)

		cached = {}
		if _base_tip_mat != null:
			var tm := _base_tip_mat.duplicate() as StandardMaterial3D
			tm.albedo_color = tip_col
			tm.emission = tip_emit
			tm.emission_energy_multiplier = 1.35 if is_crit else 0.90
			cached["tip"] = tm
		if _base_body_mat != null:
			var bm := _base_body_mat.duplicate() as StandardMaterial3D
			bm.albedo_color = body_col
			bm.emission = body_col.lerp(tip_emit, 0.25)
			bm.emission_energy_multiplier = 0.65
			cached["body"] = bm
		if _base_casing_mat != null:
			var cm := _base_casing_mat.duplicate() as StandardMaterial3D
			cm.albedo_color = casing_col
			cm.emission = casing_col
			cm.emission_energy_multiplier = 0.78
			cached["casing"] = cm
		if _base_trail_mat != null:
			var trm := _base_trail_mat.duplicate() as StandardMaterial3D
			trm.albedo_color = trail_col
			cached["trail"] = trm
		if _base_halo_mat != null:
			var hm := _base_halo_mat.duplicate() as StandardMaterial3D
			hm.albedo_color = halo_col
			cached["halo"] = hm
		_shared_style_mats[cache_key] = cached

	_tip_mat = cached.get("tip", null) as StandardMaterial3D
	_body_mat = cached.get("body", null) as StandardMaterial3D
	_casing_mat = cached.get("casing", null) as StandardMaterial3D
	_trail_mat = cached.get("trail", null) as StandardMaterial3D
	_halo_mat = cached.get("halo", null) as StandardMaterial3D

	if bullet_body != null and _body_mat != null:
		bullet_body.set_surface_override_material(0, _body_mat)
	if bullet_casing != null and _casing_mat != null:
		bullet_casing.set_surface_override_material(0, _casing_mat)
	if aura_trail != null and _trail_mat != null:
		aura_trail.set_surface_override_material(0, _trail_mat)
	if seal_halo != null and _halo_mat != null:
		seal_halo.set_surface_override_material(0, _halo_mat)


func _physics_process(delta: float) -> void:
	if _released:
		return

	_lifetime -= delta
	if _lifetime <= 0.0:
		_release_self()
		return

	_spin_time += delta
	# Fetch enemies group once per physics tick (shared by homing + hit test).
	var enemies := get_tree().get_nodes_in_group(&"enemies_3d")

	# Gentle homing + sinusoidal winding path for Spirit Lanterns wisps (no heavy extra nodes!)
	if _homing_strength > 0.0:
		var best_enemy: Node3D = null
		var best_d2: float = 100.0  # 10 m homing awareness
		for node in enemies:
			if not is_instance_valid(node) or not (node is Node3D):
				continue
			var en := node as Node3D
			if not en.visible or _hit_ids.has(en.get_instance_id()):
				continue
			var dx: float = en.global_position.x - global_position.x
			var dz: float = en.global_position.z - global_position.z
			var d2: float = dx * dx + dz * dz
			if d2 < best_d2 and d2 > 0.04:
				best_d2 = d2
				best_enemy = en
		if best_enemy != null:
			var to_target := Vector3(best_enemy.global_position.x - global_position.x, 0.0, best_enemy.global_position.z - global_position.z).normalized()
			var cur_ang: float = atan2(_direction.x, _direction.z)
			var tgt_ang: float = atan2(to_target.x, to_target.z)
			var diff: float = wrapf(tgt_ang - cur_ang, -PI, PI)
			var turn: float = clampf(diff, -_homing_strength * delta, _homing_strength * delta)
			_direction = _direction.rotated(Vector3.UP, turn).normalized()
		# Subtle winding lateral weave
		var weave_ang: float = sin(_spin_time * 13.0 + _wisp_phase) * 0.48 * delta
		_direction = _direction.rotated(Vector3.UP, weave_ang).normalized()
		if visual_pivot != null:
			visual_pivot.rotation.y = atan2(_direction.x, _direction.z)

	global_position += _direction * (_speed * delta)

	if _active_weapon_id == &"ofuda_barrage" and visual_pivot != null:
		# Keep yaw strictly aligned with flight _direction, subtle paper flutter around forward axis
		visual_pivot.rotation = Vector3(0.0, atan2(_direction.x, _direction.z), sin(_spin_time * 28.0) * 0.22)
	elif _active_weapon_id == &"astral_grimoire" and visual_pivot != null:
		visual_pivot.rotation = Vector3(0.0, atan2(_direction.x, _direction.z), sin(_spin_time * 22.0) * 0.30)
	if seal_halo != null and seal_halo.visible:
		seal_halo.rotation.z = _spin_time * 14.0
		var pulse := 1.0 + sin(_spin_time * 24.0) * 0.12
		seal_halo.scale = Vector3(pulse, pulse, 1.0)
	if aura_trail != null and aura_trail.visible:
		var flicker := 0.92 + sin(_spin_time * 32.0) * 0.14
		aura_trail.scale = Vector3(flicker, 1.0, flicker)

	var hit_radius: float = _hit_radius
	for node in enemies:
		if _released or _pierce_left <= 0:
			break
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var enemy := node as Node3D
		if not enemy.visible:
			continue
		var eid: int = enemy.get_instance_id()
		if _hit_ids.has(eid):
			continue

		var ex: float = enemy.global_position.x - global_position.x
		var ez: float = enemy.global_position.z - global_position.z
		var e_rad: float = float(enemy.get(&"hit_radius")) if enemy.get(&"hit_radius") != null else 0.5
		var comb: float = hit_radius + e_rad
		if ex * ex + ez * ez <= comb * comb:
			_hit_ids[eid] = true
			enemy.call(&"take_projectile_hit", _damage, _is_crit, _direction * 6.5)
			_pierce_left -= 1
			if _pierce_left <= 0:
				_release_self()
				return


func _release_self() -> void:
	if _released:
		return
	_released = true
	PoolManager.release(self)
