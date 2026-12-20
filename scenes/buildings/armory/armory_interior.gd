extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Elongated fortified dark-stone Armory room facing straight south (+Z) toward HD-2D camera
const ROOM_HALF_W := 6.6
const ROOM_Z_MIN := -3.8
const ROOM_Z_MAX := 3.4

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _sconce_flames: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-ROOM_HALF_W + 0.58, ROOM_Z_MIN + 0.65))
	walk_bounds.set_meta(&"max_xz", Vector2(ROOM_HALF_W - 0.58, ROOM_Z_MAX - 0.52))

	# Frame entire 13.2m elongated armory cleanly below top HUD & above bottom control hints
	camera_config.set_meta(&"min_cam", Vector2(-0.5, -0.5))
	camera_config.set_meta(&"max_cam", Vector2(0.5, 0.5))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 14.0, 28.4))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.48, -0.65))

	_build_interior()


func _process(delta: float) -> void:
	_time_elapsed += delta
	for entry in _sconce_flames:
		var node := entry["node"] as Node3D
		var phase: float = float(entry["phase"])
		var f: float = 1.0 + 0.09 * sin(_time_elapsed * 6.8 + phase) + 0.05 * cos(_time_elapsed * 11.4 + phase)
		node.scale = Vector3(f, f * 1.12, f)

	for mote in _dust_motes:
		var m_node := mote["node"] as Node3D
		var base_pos := mote["base"] as Vector3
		var phase: float = float(mote["phase"])
		m_node.position = base_pos + Vector3(
			sin(_time_elapsed * 0.55 + phase) * 0.18,
			sin(_time_elapsed * 0.85 + phase * 1.3) * 0.14,
			cos(_time_elapsed * 0.50 + phase * 0.7) * 0.16
		)


func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null or tex.get_width() < 16:
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


func _mat_surf(
	fname: String,
	surf_w: float,
	surf_h: float,
	tint: Color = Color.WHITE,
	roughness: float = 0.88,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0,
	one_to_one: bool = false
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = Vector2.ONE if one_to_one else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0, emission_energy: float = 0.0, emission_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.55
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_interior() -> void:
	var room_w: float = ROOM_HALF_W * 2.0
	var room_d: float = ROOM_Z_MAX - ROOM_Z_MIN
	var room_cz: float = (ROOM_Z_MIN + ROOM_Z_MAX) * 0.5

	# Correction 1: Solid Dark Stone Walls matching exterior (ZERO plaster, ZERO cross-braces!)
	var floor_stone := _mat_surf("floor_armory_flagstone.png", room_w, room_d, Color(0.86, 0.88, 0.94, 1.0), 0.92)
	floor_stone.metallic_specular = 0.0
	var deck_oak := _mat_surf("wood_floor_workshop.png", 3.6, 2.4, Color(0.86, 0.82, 0.78, 1.0), 0.90)
	deck_oak.metallic_specular = 0.0
	var plinth_mat := _mat_surf("stone_foundation_dark.png", room_w + 1.2, 0.9, Color(0.70, 0.72, 0.78, 1.0), 0.92)
	var wall_ashlar := _mat_surf("stone_armory_ashlar.png", room_w, 2.74, Color(0.92, 0.94, 0.98, 1.0), 0.90)
	var wall_ashlar_side := _mat_surf("stone_armory_ashlar.png", room_d, 2.74, Color(0.90, 0.92, 0.96, 1.0), 0.90)
	var wall_stone_trim := _mat_surf("stone_foundation_dark.png", 4.0, 1.0, Color(0.80, 0.82, 0.88, 1.0), 0.90)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 2.0, Color(0.86, 0.82, 0.78, 1.0), 0.86)
	var wood_warm := _mat_surf("wood_floor_warm.png", 2.6, 1.0, Color(0.84, 0.76, 0.68, 1.0), 0.82)

	var rush_mat := _mat_surf("mat_rush_woven.png", 1.25, 0.64, Color(0.76, 0.72, 0.68, 1.0), 0.98, Color.BLACK, 0.0, true)
	rush_mat.metallic = 0.0
	rush_mat.metallic_specular = 0.0

	var runner_mat := _mat_surf("carpet_artisan_crimson.png", 1.68, 4.10, Color(0.90, 0.86, 0.88, 1.0), 0.96, Color.BLACK, 0.0, false)
	runner_mat.uv1_scale = Vector3(1.0, 2.5, 1.0)
	runner_mat.metallic = 0.0
	runner_mat.metallic_specular = 0.0

	var win_warm := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.94, 0.78, 0.56, 1.0), 0.25, Color(0.95, 0.58, 0.20, 1.0), 0.44, true)
	var iron_mat := _mat_solid(Color(0.22, 0.24, 0.30, 1.0), 0.42, 0.72)
	var fire_mat := _mat_solid(Color(1.0, 0.58, 0.18, 1.0), 0.25, 0.0, 0.92, Color(1.0, 0.54, 0.16, 1.0))
	var threshold_mat := _mat_solid(Color(0.20, 0.22, 0.26, 1.0), 0.96, 0.0)

	# 1. Plinth, Dark Flagstone Floor, Low Oak Side Display Decks & Center Crimson Walkway Runner
	_add_box(Vector3(room_w + 0.9, 0.64, room_d + 0.9), Vector3(0.0, -0.34, room_cz), plinth_mat)
	_add_box(Vector3(room_w, 0.18, room_d), Vector3(0.0, -0.09, room_cz), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Subtle low dark-oak display decks flanking the center stone promenade (clear 2.4m central path!)
	_add_box(Vector3(3.75, 0.024, 5.45), Vector3(-4.25, 0.012, -0.25), deck_oak, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(3.75, 0.024, 5.45), Vector3(4.25, 0.012, -0.25), deck_oak, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Crimson woven walkway runner leading straight from Entrance Door (z=+3.35) to Long Counter (z=-1.28)
	_add_box(Vector3(1.68, 0.022, 4.10), Vector3(0.0, 0.011, 0.95), runner_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(1.36, 0.026, 0.62), Vector3(0.0, 0.013, ROOM_Z_MAX - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. Solid Dark Stone Masonry Perimeter Walls + Iron-Barred Windows + Cutaway South Wall
	_build_walls(wall_ashlar, wall_ashlar_side, wall_stone_trim, wood_dark, iron_mat, threshold_mat, fire_mat, win_warm)

	# 3. Center Counter Alcove (SAME Shield+Anvil+Single-Axe Crest!) & Long Oak-and-Iron Shop Counter
	_build_center_counter_bay(wall_ashlar, wall_stone_trim, wood_dark, wood_warm, iron_mat, fire_mat)

	# 4. Left Melee Bay (Sword Racks, Upright Spear/Halberd Row, Wall Shields — NO crossed blades!)
	_build_left_melee_bay()

	# 5. Right Archery & Training Bay (Wall Bow Racks, Arrow Chests, Training Dummy, Wall Shields)
	_build_right_archery_and_dummy_bay()

	# 6. Wrought-Iron Wall Sconces & Standing Iron Corner Lanterns (`lentera besi`)
	_build_lanterns(iron_mat, fire_mat)

	# 7. Strictly 3 Room OmniLight3D Shadowless (+ 1 player = 4 max <= 8)
	_add_room_omni(Vector3(-4.15, 2.20, -0.55), Color(1.0, 0.78, 0.46, 1.0), 1.65, 9.2)
	_add_room_omni(Vector3(0.0, 2.25, -1.65), Color(1.0, 0.80, 0.52, 1.0), 1.72, 9.5)
	_add_room_omni(Vector3(4.15, 2.20, -0.45), Color(1.0, 0.78, 0.46, 1.0), 1.65, 9.2)

	_spawn_dust_sparks()


func _mat_tex(
	fname: String,
	surf_w: float,
	surf_h: float,
	tint: Color = Color.WHITE,
	roughness: float = 0.88,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0,
	one_to_one: bool = false
) -> StandardMaterial3D:
	return _mat_surf(fname, surf_w, surf_h, tint, roughness, emission, emission_energy, one_to_one)


func _build_walls(
	ashlar_back: Material,
	ashlar_side: Material,
	stone_trim: Material,
	wood_dark: Material,
	iron_mat: Material,
	threshold_mat: Material,
	fire_mat: Material,
	win_warm: Material
) -> void:
	var room_w: float = ROOM_HALF_W * 2.0
	var room_d: float = ROOM_Z_MAX - ROOM_Z_MIN
	var room_cz: float = (ROOM_Z_MIN + ROOM_Z_MAX) * 0.5
	var wall_h: float = 2.74

	# Solid Dark Stone North Wall + Heavy Stone Plinth + Stone Buttress Pilasters (ZERO plaster!)
	_add_box(Vector3(room_w + 0.6, 0.46, 0.42), Vector3(0.0, 0.23, ROOM_Z_MIN - 0.16), stone_trim)
	_add_box(Vector3(room_w + 0.6, wall_h - 0.42, 0.34), Vector3(0.0, 0.44 + (wall_h - 0.42) * 0.5, ROOM_Z_MIN - 0.18), ashlar_back)
	_add_box(Vector3(room_w + 0.7, 0.20, 0.44), Vector3(0.0, wall_h + 0.08, ROOM_Z_MIN - 0.16), stone_trim)

	# West & East Dark Stone Side Walls
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (ROOM_HALF_W + 0.18)
		_add_box(Vector3(0.42, 0.46, room_d + 0.4), Vector3(wx, 0.23, room_cz), stone_trim)
		_add_box(Vector3(0.34, wall_h - 0.42, room_d + 0.4), Vector3(wx, 0.44 + (wall_h - 0.42) * 0.5, room_cz), ashlar_side)
		_add_box(Vector3(0.44, 0.20, room_d + 0.4), Vector3(wx - sx * 0.02, wall_h + 0.06, room_cz), stone_trim)

	# Stone Buttress Pilasters framing Counter Niche & Side Bays
	for px in [-ROOM_HALF_W + 0.04, -2.28, 2.28, ROOM_HALF_W - 0.04]:
		_add_box(Vector3(0.30, wall_h + 0.04, 0.22), Vector3(px, wall_h * 0.5, ROOM_Z_MIN - 0.02), stone_trim)

	# Iron-Barred Stone Windows on West & East Walls (glowing warm amber)
	for wz in [-1.85, 0.95]:
		_build_side_window(Vector3(-ROOM_HALF_W + 0.02, 1.62, wz), 90.0, stone_trim, iron_mat, win_warm)
		_build_side_window(Vector3(ROOM_HALF_W - 0.02, 1.62, wz), -90.0, stone_trim, iron_mat, win_warm)

	# Low South Cutaway Stone Parapet Wall + Centered Entrance Gate (x = 0.0, z = +3.4)
	var wing_w: float = ROOM_HALF_W - 1.10
	var wing_cx: float = 1.10 + wing_w * 0.5
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(wing_w + 0.2, 0.42, 0.34), Vector3(sx * wing_cx, 0.21, ROOM_Z_MAX + 0.16), stone_trim)
		_add_box(Vector3(0.26, 0.84, 0.34), Vector3(sx * 1.06, 0.42, ROOM_Z_MAX + 0.15), stone_trim)
		_add_mini_lantern(Vector3(sx * 1.06, 0.92, ROOM_Z_MAX + 0.15), iron_mat, fire_mat)
	_add_box(Vector3(1.92, 0.05, 0.38), Vector3(0.0, 0.025, ROOM_Z_MAX + 0.16), threshold_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Subtle Dark Oak Rear Counter Arch Beam Framing Alcove Only (no X cross-braces!)
	_add_box(Vector3(4.56, 0.16, 0.22), Vector3(0.0, 2.58, ROOM_Z_MIN + 0.18), wood_dark)

	# Airtight Stone Perimeter Physics Colliders
	_add_collider(Vector3(room_w + 1.2, 3.0, 0.7), Vector3(0.0, 1.5, ROOM_Z_MIN - 0.35))
	_add_collider(Vector3(0.7, 3.0, room_d + 1.0), Vector3(-ROOM_HALF_W - 0.35, 1.5, room_cz))
	_add_collider(Vector3(0.7, 3.0, room_d + 1.0), Vector3(ROOM_HALF_W + 0.35, 1.5, room_cz))
	_add_collider(Vector3(room_w + 1.2, 3.0, 0.7), Vector3(0.0, 1.5, ROOM_Z_MAX + 0.35))


func _build_center_counter_bay(
	ashlar_back: Material,
	stone_trim: Material,
	wood_dark: Material,
	wood_warm: Material,
	iron_mat: Material,
	fire_mat: Material
) -> void:
	# 1. Rear Stone Niche behind Seraphina + Exact Exterior Shield+Anvil+Single-Axe Crest (Correction 2!)
	var ashlar_niche := _mat_surf("stone_armory_ashlar.png", 2.25, 1.95, Color(0.86, 0.88, 0.94, 1.0), 0.90)
	_add_box(Vector3(2.25, 1.95, 0.14), Vector3(0.0, 1.48, ROOM_Z_MIN + 0.04), ashlar_niche)
	_add_box(Vector3(2.35, 0.12, 0.22), Vector3(0.0, 2.46, ROOM_Z_MIN + 0.08), stone_trim)
	_add_prop_sprite("crest_armory_shield.png", Vector3(0.0, 1.92, ROOM_Z_MIN + 0.14), 0.88, "center", false, Color(0.95, 0.96, 1.0, 1.0))

	# Flanking wall shields beside niche (crimson single-axe left, royal lion right — ZERO crossed blades!)
	_add_prop_sprite("prop_armory_shield_axe.png", Vector3(-1.55, 1.82, ROOM_Z_MIN + 0.09), 0.66, "center", false, Color(0.95, 0.94, 0.94, 1.0))
	_add_prop_sprite("prop_armory_shield_royal.png", Vector3(1.55, 1.82, ROOM_Z_MIN + 0.09), 0.66, "center", false, Color(0.95, 0.94, 0.94, 1.0))

	# 2. Long Oak-and-Iron Shop Counter (`konter panjang` at z = -1.60 -> Player walks up to z = -0.95 inside 2.65m interact radius!)
	var cz: float = -1.60
	var cw: float = 4.45
	_add_box(Vector3(cw, 0.84, 0.60), Vector3(0.0, 0.42, cz), wood_dark)
	_add_box(Vector3(cw + 0.16, 0.10, 0.72), Vector3(0.0, 0.89, cz), wood_warm)
	# Heavy iron vertical straps reinforcing the front of the counter
	for sx in [-1.85, -0.92, 0.0, 0.92, 1.85]:
		_add_box(Vector3(0.11, 0.84, 0.04), Vector3(sx, 0.42, cz + 0.31), iron_mat)
	_add_box(Vector3(cw + 0.04, 0.07, 0.04), Vector3(0.0, 0.76, cz + 0.31), iron_mat)
	# Iron counter lantern at left end
	_add_mini_lantern(Vector3(-1.72, 0.94, cz + 0.06), iron_mat, fire_mat)
	_add_collider(Vector3(cw + 0.14, 1.15, 0.74), Vector3(0.0, 0.58, cz))


func _build_left_melee_bay() -> void:
	# 1. Wall-Mounted Shields along Back-Left Stone Wall (lowered below top-left HUD, NO crossed blades!)
	_add_prop_sprite("prop_armory_shield_anvil.png", Vector3(-5.25, 1.72, ROOM_Z_MIN + 0.09), 0.66, "center", false, Color(0.95, 0.95, 0.98, 1.0))
	_add_prop_sprite("prop_armory_shield_axe.png", Vector3(-4.22, 1.72, ROOM_Z_MIN + 0.09), 0.66, "center", false, Color(0.95, 0.95, 0.98, 1.0))
	_add_prop_sprite("prop_armory_shield_anvil.png", Vector3(-3.22, 1.72, ROOM_Z_MIN + 0.09), 0.64, "center", false, Color(0.95, 0.95, 0.98, 1.0))

	# 2. Upright Spear & Halberd Rack (`deretan tombak`) at Rear-Left beside Counter Niche
	_add_prop_sprite("prop_armory_spear_rack.png", Vector3(-2.95, 0.0, -2.92), 1.82, "bottom", false, Color(0.96, 0.96, 0.98, 1.0))
	_add_collider(Vector3(1.15, 1.6, 0.75), Vector3(-2.95, 0.8, -2.92))

	# 3. Standing Sword Display Racks (`rak pedang`) with Clear Aisles
	var rack_spots: Array[Vector3] = [
		Vector3(-5.05, 0.0, -2.78),
		Vector3(-3.85, 0.0, -0.32),
		Vector3(-4.95, 0.0, 1.48),
	]
	for rp in rack_spots:
		_add_prop_sprite("prop_armory_sword_rack.png", rp, 1.24, "bottom", true, Color(0.96, 0.96, 0.98, 1.0))
		_add_collider(Vector3(1.12, 1.15, 0.70), rp + Vector3(0.0, 0.58, 0.0))


func _build_right_archery_and_dummy_bay() -> void:
	# 1. Wall-Mounted Bow Racks (`gantungan busur`) + Royal Lion Shield (lowered cleanly below top-right HUD!)
	_add_prop_sprite("prop_armory_bow_rack.png", Vector3(3.38, 1.70, ROOM_Z_MIN + 0.09), 0.90, "center", false, Color(0.96, 0.95, 0.94, 1.0))
	_add_prop_sprite("prop_armory_shield_royal.png", Vector3(4.42, 1.72, ROOM_Z_MIN + 0.09), 0.64, "center", false, Color(0.96, 0.95, 0.96, 1.0))
	_add_prop_sprite("prop_armory_bow_rack.png", Vector3(5.45, 1.70, ROOM_Z_MIN + 0.09), 0.90, "center", false, Color(0.96, 0.95, 0.94, 1.0))

	# 2. Two Open Arrow & Quiver Chests (`peti anak panah`) below Bow Racks
	for cx in [3.48, 5.42]:
		var cpos := Vector3(cx, 0.0, -2.78)
		_add_prop_sprite("prop_armory_arrow_chest.png", cpos, 0.94, "bottom", true, Color(0.96, 0.94, 0.92, 1.0))
		_add_collider(Vector3(1.05, 0.95, 0.78), cpos + Vector3(0.0, 0.48, 0.0))

	# 3. Combat Training Dummy (`boneka latihan`) in Open Front-Right Training Area
	var dpos := Vector3(4.45, 0.0, 1.25)
	_add_prop_sprite("prop_armory_dummy.png", dpos, 1.54, "bottom", true, Color(0.96, 0.94, 0.90, 1.0))
	_add_collider(Vector3(0.85, 1.4, 0.85), dpos + Vector3(0.0, 0.7, 0.0))


func _build_lanterns(iron_mat: Material, fire_mat: Material) -> void:
	# 2 Standing Wrought-Iron Corner Lanterns (`lentera besi`) + 4 Wall Sconces
	for sx in [-1.0, 1.0]:
		var lpos := Vector3(sx * 5.82, 0.0, 2.38)
		_add_prop_sprite("prop_armory_iron_lantern.png", lpos, 1.48, "bottom", true, Color(1.0, 0.96, 0.92, 1.0))
		_add_collider(Vector3(0.55, 1.4, 0.55), lpos + Vector3(0.0, 0.7, 0.0))

	_build_wall_sconce(Vector3(-2.02, 1.80, ROOM_Z_MIN + 0.08), 0.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(2.02, 1.80, ROOM_Z_MIN + 0.08), 0.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(-ROOM_HALF_W + 0.08, 1.56, -0.45), 90.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(ROOM_HALF_W - 0.08, 1.56, -0.45), -90.0, iron_mat, fire_mat)


func _build_side_window(pos: Vector3, yaw_deg: float, frame_mat: Material, iron_mat: Material, win_mat: Material) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(h)
	var sz := Vector2(0.58, 0.86)
	_add_child_box(h, Vector3(sz.x, sz.y, 0.03), Vector3.ZERO, win_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_child_box(h, Vector3(0.09, sz.y + 0.12, 0.12), Vector3(-sz.x * 0.5 - 0.04, 0.0, 0.03), frame_mat)
	_add_child_box(h, Vector3(0.09, sz.y + 0.12, 0.12), Vector3(sz.x * 0.5 + 0.04, 0.0, 0.03), frame_mat)
	_add_child_box(h, Vector3(sz.x + 0.20, 0.10, 0.14), Vector3(0.0, sz.y * 0.5 + 0.04, 0.04), frame_mat)
	_add_child_box(h, Vector3(sz.x + 0.22, 0.10, 0.16), Vector3(0.0, -sz.y * 0.5 - 0.04, 0.05), frame_mat)
	for bx in [-0.14, 0.0, 0.14]:
		_add_child_box(h, Vector3(0.03, sz.y, 0.04), Vector3(bx, 0.0, 0.03), iron_mat)


func _build_wall_sconce(pos: Vector3, yaw_deg: float, iron_mat: Material, fire_mat: Material) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(h)
	_add_child_box(h, Vector3(0.06, 0.22, 0.05), Vector3(0.0, 0.0, 0.02), iron_mat)
	_add_child_box(h, Vector3(0.05, 0.05, 0.16), Vector3(0.0, 0.08, 0.09), iron_mat)
	var fl := _add_child_cyl(h, 0.048, 0.13, Vector3(0.0, 0.14, 0.16), fire_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_sconce_flames.append({"node": fl, "phase": pos.x * 1.1 + pos.z})
	_add_child_box(h, Vector3(0.14, 0.04, 0.14), Vector3(0.0, 0.22, 0.16), iron_mat)


func _add_mini_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.18, 0.04, 0.18), pos + Vector3(0.0, 0.02, 0.0), iron_mat)
	var core := _add_cylinder(0.055, 0.14, pos + Vector3(0.0, 0.11, 0.0), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_sconce_flames.append({"node": core, "phase": pos.x * 1.4 + pos.z})
	_add_box(Vector3(0.20, 0.045, 0.20), pos + Vector3(0.0, 0.20, 0.0), iron_mat)


func _add_prop_sprite(fname: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
	var tex := _load_tex_safe(PROP_DIR + fname)
	if tex == null:
		return null
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = height_m / float(maxi(1, tex.get_height()))
	var y_off: float = height_m * 0.48 if anchor_mode == "bottom" else (-height_m * 0.48 if anchor_mode == "top" else 0.0)
	sp.position = pos + Vector3(0.0, y_off, 0.0)
	sp.shaded = true
	sp.modulate = tint
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard_y else BaseMaterial3D.BILLBOARD_DISABLED
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(sp)
	return sp


func _load_tex_safe(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null or tex.get_width() < 16:
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> OmniLight3D:
	if _omni_count >= 3:
		return null
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.25)
	add_child(light)
	_omni_count += 1
	return light


func _spawn_dust_sparks() -> void:
	var spark_mat := _mat_solid(Color(1.0, 0.86, 0.52, 0.86), 0.2, 0.0, 1.10, Color(1.0, 0.78, 0.36))
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.042, 0.042)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	for _i in range(10):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-5.8, 5.8), rng.randf_range(0.8, 2.2), rng.randf_range(-3.0, 2.4))
		mi.position = bp
		add_child(mi)
		_dust_motes.append({"node": mi, "base": bp, "phase": rng.randf_range(0.0, TAU)})


func _add_child_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_child_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := _add_child_box(self, size, pos, mat, cast_mode)
	mi.rotation_degrees = rot_deg
	return mi


func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := _add_child_cyl(self, radius, height, pos, mat, cast_mode)
	mi.rotation_degrees = rot_deg
	return mi


func _add_collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
