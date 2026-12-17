class_name BuildingStandards
extends RefCounted

const TEXEL_DENSITY := 32.0
const MAX_OMNILIGHTS_PER_MESH := 8
const MIN_WALKWAY_WIDTH := 1.5
const DOOR_PROXIMITY_RADIUS := 2.65
const GATE_PROXIMITY_RADIUS := 3.60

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
