class_name BuildingStandards
extends RefCounted

const TEXEL_DENSITY := 32.0
const MAX_OMNILIGHTS_PER_MESH := 8
const MIN_WALKWAY_WIDTH := 1.5
const DOOR_PROXIMITY_RADIUS := 2.65
const GATE_PROXIMITY_RADIUS := 3.60

# Standar pintu eksterior wajib seluruh bangunan:
# - Setiap bangunan wajib memiliki daun pintu bermesh/sprite yang terletak di depan bidang dinding (min clearance Z),
#   bingkai/kusen yang menjorok keluar, ambang/undakan dasar, dan lentera di samping pintu.
# - Warna/kecerahan daun pintu wajib kontras terhadap dinding agar tidak tenggelam dalam bayangan gelap.
const DOOR_MIN_CLEARANCE_Z := 0.02
const DOOR_MIN_FRAME_PROTRUSION := 0.08
const DOOR_MIN_CONTRAST_LUMA_DIFF := 0.12

# Standard aturan lantai 2 dekoratif untuk Arsip Kerajaan (library) & Tavern (tavern):
# - Tangga diblokir dengan StaticBody3D di lantai dasar (y = 0.0) agar tidak bisa dinaiki.
# - Balkon/mezzanine lantai 2 hanya diletakkan sepanjang dinding utara (z <= min_walk_z),
#   sehingga kamera depan tidak pernah menutupi karakter pemain atau NPC di lantai 1.
const DECORATIVE_SECOND_FLOOR_IDS := [&"library", &"tavern"]


static func uv_scale_for_surface(width_m: float, height_m: float, tex_px: float = 64.0) -> Vector2:
	var meters_per_tile: float = maxf(0.25, tex_px / TEXEL_DENSITY)
	return Vector2(width_m / meters_per_tile, height_m / meters_per_tile)


static func make_nearest_material(
	albedo_tex: Texture2D,
	normal_tex: Texture2D = null,
	tint: Color = Color.WHITE,
	uv_scale: Vector2 = Vector2.ONE,
	roughness_val: float = 0.84,
	allow_emission: bool = false,
	emission_color: Color = Color.BLACK,
	emission_energy: float = 0.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness_val
	mat.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if albedo_tex != null:
		mat.albedo_texture = albedo_tex
	if normal_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = normal_tex
		mat.normal_scale = 1.0
	if allow_emission and emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_color
		mat.emission_energy_multiplier = minf(emission_energy, 1.1)
	return mat


static func configure_shadowless_omni(pos: Vector3, col: Color, energy: float, light_range: float, attenuation: float = 1.25) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = attenuation
	light.shadow_enabled = false
	return light


static func add_nonwalkable_stair_blocker(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "StairBlocker"
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


static func build_standard_door_assembly(
	parent: Node3D,
	base_pos: Vector3,
	leaf_size: Vector2,
	leaf_mat: Material,
	frame_mat: Material,
	step_mat: Material,
	iron_mat: Material,
	double_leaf: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.name = "StandardDoorAssembly"
	root.position = base_pos
	parent.add_child(root)

	# 1. Protruding threshold stone step at door base
	var step := MeshInstance3D.new()
	var step_box := BoxMesh.new()
	step_box.size = Vector3(leaf_size.x + 0.44, 0.09, 0.42)
	step.mesh = step_box
	step.material_override = step_mat
	step.position = Vector3(0.0, 0.045, 0.20)
	step.rotation_degrees = Vector3(0.0, 0.8, 0.0)
	root.add_child(step)

	# 2. Protruding side jambs & header lintel (>= DOOR_MIN_FRAME_PROTRUSION)
	var jw: float = 0.16
	var j_depth: float = 0.16
	var j_z: float = DOOR_MIN_CLEARANCE_Z + 0.05
	for sx in [-1.0, 1.0]:
		var jamb := MeshInstance3D.new()
		var jb := BoxMesh.new()
		jb.size = Vector3(jw, leaf_size.y + 0.04, j_depth)
		jamb.mesh = jb
		jamb.material_override = frame_mat
		jamb.position = Vector3(sx * (leaf_size.x * 0.5 + jw * 0.5), (leaf_size.y + 0.04) * 0.5, j_z)
		root.add_child(jamb)

	var lintel := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(leaf_size.x + jw * 2.0 + 0.08, 0.18, j_depth + 0.04)
	lintel.mesh = lb
	lintel.material_override = frame_mat
	lintel.position = Vector3(0.0, leaf_size.y + 0.10, j_z + 0.01)
	root.add_child(lintel)

	# 3. Solid contrasting door leaf cleanly in front of wall face (>= DOOR_MIN_CLEARANCE_Z)
	var leaf := MeshInstance3D.new()
	var d_box := BoxMesh.new()
	d_box.size = Vector3(leaf_size.x, leaf_size.y, 0.08)
	leaf.mesh = d_box
	leaf.material_override = leaf_mat
	leaf.position = Vector3(0.0, leaf_size.y * 0.5 + 0.04, DOOR_MIN_CLEARANCE_Z + 0.02)
	root.add_child(leaf)

	var hw_z: float = DOOR_MIN_CLEARANCE_Z + 0.07
	if double_leaf:
		var seam := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.045, leaf_size.y - 0.04, 0.03)
		seam.mesh = sb
		seam.material_override = iron_mat
		seam.position = Vector3(0.0, leaf_size.y * 0.5 + 0.04, hw_z)
		root.add_child(seam)

	for sy_ratio in [0.28, 0.72]:
		var strap := MeshInstance3D.new()
		var stb := BoxMesh.new()
		stb.size = Vector3(leaf_size.x * 0.84, 0.045, 0.028)
		strap.mesh = stb
		strap.material_override = iron_mat
		strap.position = Vector3(0.0 if double_leaf else -leaf_size.x * 0.05, leaf_size.y * sy_ratio + 0.04, hw_z)
		root.add_child(strap)

	var handle_xs: Array[float] = [-0.14, 0.14]
	if not double_leaf:
		handle_xs = [leaf_size.x * 0.28]
	for hx in handle_xs:
		var ring := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(0.065, 0.085, 0.035)
		ring.mesh = rb
		ring.material_override = iron_mat
		ring.position = Vector3(hx, leaf_size.y * 0.48 + 0.04, hw_z + 0.01)
		root.add_child(ring)

	return root
