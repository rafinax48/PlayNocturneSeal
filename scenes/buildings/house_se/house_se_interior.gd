extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

const ROOM_W := 10.40
const ROOM_D := 7.60
const HALF_W := ROOM_W * 0.5
const HALF_D := ROOM_D * 0.5
const WALL_H := 2.75

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-HALF_W + 0.65, -HALF_D + 0.65))
	walk_bounds.set_meta(&"max_xz", Vector2(HALF_W - 0.65, HALF_D - 0.60))

	# Straight front-facing framing showing all 3 zones (Training Hall, Bunk Barracks, Strategy Table) completely below HUD
	camera_config.set_meta(&"min_cam", Vector2(-0.4, -0.4))
	camera_config.set_meta(&"max_cam", Vector2(0.4, 0.4))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 14.8, 28.6))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.25, -0.30))

	_build_interior()


func _process(delta: float) -> void:
	_time_elapsed += delta
	for mote in _dust_motes:
		var m_node := mote["node"] as Node3D
		var base_pos := mote["base"] as Vector3
		var phase: float = float(mote["phase"])
		m_node.position = base_pos + Vector3(
			sin(_time_elapsed * 0.52 + phase) * 0.14,
			sin(_time_elapsed * 0.80 + phase * 1.3) * 0.12,
			cos(_time_elapsed * 0.48 + phase * 0.7) * 0.14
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
	roughness: float = 0.88
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.50
	return m


func _build_interior() -> void:
	# Tahap 13D-1: brightened stone/wood floors + crisp ~0.5m running-bond interior stone walls (stone_knight_exterior.png)
	var floor_stone := _mat_surf("floor_knight_stone.png", ROOM_W, ROOM_D, Color(1.44, 1.38, 1.30, 1.0), 0.95)
	floor_stone.metallic_specular = 0.0
	var wood_deck_front := _mat_surf("wood_knight_planks.png", 3.75, 2.90, Color(1.36, 1.28, 1.18, 1.0), 0.94)
	wood_deck_front.metallic_specular = 0.0
	var wood_deck_barracks := _mat_surf("wood_knight_planks.png", 5.30, 2.85, Color(1.34, 1.26, 1.16, 1.0), 0.94)
	wood_deck_barracks.metallic_specular = 0.0
	var wall_stone := _mat_surf("stone_knight_exterior.png", ROOM_W, WALL_H, Color(0.84, 0.81, 0.77, 1.0), 0.90)
	var wall_side := _mat_surf("stone_knight_exterior.png", ROOM_D, WALL_H, Color(0.82, 0.79, 0.75, 1.0), 0.90)
	var wall_low := _mat_surf("stone_knight_exterior.png", 4.2, 0.46, Color(0.76, 0.73, 0.69, 1.0), 0.92)
	var wall_pillar := _mat_surf("stone_knight_exterior.png", 0.55, WALL_H, Color(0.74, 0.71, 0.67, 1.0), 0.92)
	var wood_dark := _mat_surf("wood_knight_planks.png", 2.0, 1.4, Color(0.92, 0.88, 0.84, 1.0), 0.88)
	var rush_mat := _mat_surf("mat_rush_woven.png", 1.70, 0.72, Color(0.74, 0.70, 0.66, 1.0), 0.98)
	rush_mat.metallic = 0.0
	rush_mat.metallic_specular = 0.0
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)

	# ---------------------------------------------------------
	# 1. STONE HALL FLOOR + WOODEN PLANK INLAYS MATCHING 3 ZONES
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(ROOM_W + 0.36, 0.30, ROOM_D + 0.36), Vector3(0.0, -0.25, 0.0), wall_low)

	# Training Hall Left Deck (-4.90..-1.15, z +0.45..+3.35) & Right Armor Deck (+1.15..+4.90)
	_add_box(Vector3(3.75, 0.024, 2.90), Vector3(-3.025, 0.012, 1.90), wood_deck_front, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(3.75, 0.024, 2.90), Vector3(3.025, 0.012, 1.90), wood_deck_front, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Rear-Left Barracks Wood Deck (-4.90..+0.40, z -3.55..-0.70)
	_add_box(Vector3(5.30, 0.024, 2.85), Vector3(-2.25, 0.012, -2.125), wood_deck_barracks, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# South exit rush threshold mat
	_add_box(Vector3(1.68, 0.025, 0.72), Vector3(0.0, 0.012, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. PERIMETER WARM STONE WALLS (Low 0.46m South Cutaway + Pillar Separating Strategy Corner)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.24, WALL_H, 0.28), Vector3(0.0, WALL_H * 0.5, -HALF_D - 0.06), wall_stone)
	_add_box(Vector3(0.28, WALL_H, ROOM_D + 0.24), Vector3(-HALF_W - 0.06, WALL_H * 0.5, 0.0), wall_side)
	_add_box(Vector3(0.28, WALL_H, ROOM_D + 0.24), Vector3(HALF_W + 0.06, WALL_H * 0.5, 0.0), wall_side)
	# North wall pilaster separating Barracks & Strategy Corner
	_add_box(Vector3(0.54, WALL_H, 0.34), Vector3(0.95, WALL_H * 0.5, -HALF_D + 0.05), wall_pillar)

	# Low 0.46m cutaway south wall with open 1.90m center doorway
	var seg_w: float = HALF_W - 0.95
	_add_box(Vector3(seg_w, 0.46, 0.26), Vector3(-HALF_W + seg_w * 0.5, 0.23, HALF_D + 0.04), wall_low)
	_add_box(Vector3(seg_w, 0.46, 0.26), Vector3(HALF_W - seg_w * 0.5, 0.23, HALF_D + 0.04), wall_low)
	_add_box(Vector3(seg_w + 0.06, 0.08, 0.32), Vector3(-HALF_W + seg_w * 0.5, 0.48, HALF_D + 0.04), wood_dark)
	_add_box(Vector3(seg_w + 0.06, 0.08, 0.32), Vector3(HALF_W - seg_w * 0.5, 0.48, HALF_D + 0.04), wood_dark)
	# Twin short doorway lanterns with LayeredOrganicFlame
	for sx in [-1.02, 1.02]:
		_add_box(Vector3(0.24, 0.62, 0.24), Vector3(sx, 0.31, HALF_D + 0.04), wall_low)
		_add_box(Vector3(0.16, 0.04, 0.16), Vector3(sx, 0.64, HALF_D + 0.04), iron_mat)
		var d_fl := LayeredOrganicFlame.new()
		d_fl.configure(0.13, 0.19, 0.08, false, null, 0.0)
		d_fl.position = Vector3(sx, 0.66, HALF_D + 0.04)
		add_child(d_fl)

	# Colliders on perimeter walls
	_add_collider(Vector3(ROOM_W + 0.6, 3.0, 0.5), Vector3(0.0, 1.5, -HALF_D - 0.1))
	_add_collider(Vector3(ROOM_W + 0.6, 3.0, 0.5), Vector3(0.0, 1.5, HALF_D + 0.2))
	_add_collider(Vector3(0.5, 3.0, ROOM_D + 0.6), Vector3(-HALF_W - 0.1, 1.5, 0.0))
	_add_collider(Vector3(0.5, 3.0, ROOM_D + 0.6), Vector3(HALF_W + 0.1, 1.5, 0.0))

	# ---------------------------------------------------------
	# 3. ZONE 1 (FRONT): AULA LATIHAN — Dummy, Sword Rack, Chest, Asymmetric Plate Armor
	# ---------------------------------------------------------
	_add_prop_sprite("prop_knight_dummy.png", Vector3(-3.75, 0.024, 2.05), 1.32, "bottom", true, Color(0.95, 0.93, 0.90, 1.0))
	_add_collider(Vector3(0.75, 1.3, 0.75), Vector3(-3.75, 0.65, 2.05))
	# Tahap 15A anti-slop wear: wood-chip shavings scattered around practice dummy + sparring scuff & leaning practice sword
	var wood_shave := _mat_solid(Color(0.56, 0.44, 0.26, 1.0), 0.94)
	var spar_scuff := _mat_solid(Color(0.14, 0.13, 0.12, 1.0), 0.98)
	for ws in [Vector3(-3.42, 0.028, 2.28), Vector3(-3.98, 0.028, 2.34), Vector3(-3.58, 0.028, 1.72), Vector3(-4.06, 0.028, 1.88)]:
		_add_box(Vector3(0.11, 0.014, 0.055), ws, wood_shave, Vector3(0.0, ws.x * 48.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.74, 0.010, 0.48), Vector3(2.92, 0.026, 2.38), spar_scuff, Vector3(0.0, -14.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.05, 0.78, 0.03), Vector3(-1.92, 0.36, 1.48), wood_shave, Vector3(10.0, 8.0, 18.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	_add_prop_sprite("prop_knight_sword_rack.png", Vector3(-2.40, 0.024, 1.35), 1.02, "bottom", false, Color(0.95, 0.93, 0.90, 1.0))
	_add_collider(Vector3(1.10, 1.0, 0.55), Vector3(-2.40, 0.50, 1.35))

	var fl_chest := _add_prop_sprite("prop_knight_chest.png", Vector3(-1.55, 0.024, 1.48), 0.74, "bottom", false, Color(0.94, 0.92, 0.90, 1.0))
	if fl_chest != null:
		fl_chest.rotation_degrees = Vector3(0.0, 8.0, 0.0)  # slight lived-in asymmetry
	_add_collider(Vector3(0.80, 0.75, 0.60), Vector3(-1.55, 0.38, 1.48))

	# Replaced front-right full-plate mannequin (too similar to Sir Rowan's silhouette) with wall-mounted royal shield, spear rack, footlocker & bronze-tinted shield stand
	var wall_sh := _add_prop_sprite("prop_armory_shield_royal.png", Vector3(HALF_W - 0.12, 1.72, 1.85), 0.86, "center", false, Color(0.96, 0.94, 0.90, 1.0))
	if wall_sh != null:
		wall_sh.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	var east_spears := _add_prop_sprite("prop_armory_spear_rack.png", Vector3(HALF_W - 0.32, 0.024, 2.55), 1.50, "bottom", false, Color(0.94, 0.92, 0.88, 1.0))
	if east_spears != null:
		east_spears.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	_add_collider(Vector3(0.55, 1.2, 0.95), Vector3(HALF_W - 0.32, 0.60, 2.55))

	var fr_chest := _add_prop_sprite("prop_knight_chest.png", Vector3(2.35, 0.024, 2.25), 0.72, "bottom", false, Color(0.94, 0.90, 0.86, 1.0))
	if fr_chest != null:
		fr_chest.rotation_degrees = Vector3(0.0, -6.0, 0.0)
	_add_collider(Vector3(0.80, 0.72, 0.60), Vector3(2.35, 0.36, 2.25))

	_add_prop_sprite("prop_knight_armor_shield.png", Vector3(3.75, 0.024, 1.90), 1.34, "bottom", false, Color(0.94, 0.84, 0.68, 1.0))
	_add_collider(Vector3(0.75, 1.35, 0.65), Vector3(3.75, 0.68, 1.90))

	# ---------------------------------------------------------
	# 4. ZONE 2 (REAR-LEFT): BARAK TIDUR — Two-Tier Bunk Beds, Footlockers & Banner
	# ---------------------------------------------------------
	_add_prop_sprite("prop_knight_bunk_side.png", Vector3(-3.65, 0.024, -2.05), 1.98, "bottom", false, Color(0.95, 0.94, 0.92, 1.0))
	_add_collider(Vector3(1.85, 1.8, 1.10), Vector3(-3.65, 0.90, -2.05))

	_add_prop_sprite("prop_knight_bunk_front.png", Vector3(-0.75, 0.024, -2.25), 2.05, "bottom", false, Color(0.95, 0.94, 0.92, 1.0))
	_add_collider(Vector3(1.25, 1.8, 1.40), Vector3(-0.75, 0.90, -2.25))

	# Footlocker chests & small supply box at bunk foot
	_add_prop_sprite("prop_knight_chest.png", Vector3(-3.55, 0.024, -1.05), 0.74, "bottom", false, Color(0.94, 0.92, 0.90, 1.0))
	_add_prop_sprite("prop_knight_chest.png", Vector3(-0.75, 0.024, -1.15), 0.74, "bottom", false, Color(0.94, 0.92, 0.90, 1.0))
	_add_box(Vector3(0.54, 0.42, 0.44), Vector3(-2.15, 0.23, -1.55), wood_dark, Vector3(0.0, 5.0, 0.0))
	_add_collider(Vector3(0.85, 0.75, 0.65), Vector3(-3.55, 0.38, -1.05))
	_add_collider(Vector3(0.85, 0.75, 0.65), Vector3(-0.75, 0.38, -1.15))

	# Navy Winged-Shield Banner on rear barracks wall
	_add_box(Vector3(0.85, 0.06, 0.06), Vector3(-2.15, 2.38, -HALF_D + 0.09), iron_mat)
	_add_prop_sprite("banner_knight_winged_shield.png", Vector3(-2.15, 2.34, -HALF_D + 0.12), 1.38, "top", false, Color(0.96, 0.98, 1.0, 1.0))

	# ---------------------------------------------------------
	# 5. ZONE 3 (REAR-RIGHT): SUDUT MEJA STRATEGI — Large Table, Unrolled Map, Lantern, Chair & Banner
	# ---------------------------------------------------------
	var st_pos := Vector3(3.05, 0.0, -2.05)
	_build_strategy_table(st_pos, wood_dark, iron_mat)
	_add_collider(Vector3(2.40, 1.0, 1.35), st_pos + Vector3(0.0, 0.50, 0.0))

	# Large unrolled parchment map + tactical weights + scrolls + inkwell tilted cleanly toward camera (unshaded crisp so zero torch glare!)
	var map_sp := _add_prop_sprite("prop_knight_strategy_map.png", st_pos + Vector3(-0.15, 0.96, 0.02), 1.48, "center", false, Color(0.84, 0.80, 0.74, 1.0))
	if map_sp != null:
		map_sp.shaded = false
		map_sp.rotation_degrees = Vector3(-56.0, 0.0, -2.0)

	# Small warm table lantern beside strategy map
	_add_box(Vector3(0.18, 0.04, 0.18), st_pos + Vector3(0.82, 0.84, -0.34), iron_mat)
	var tbl_fl := LayeredOrganicFlame.new()
	tbl_fl.configure(0.13, 0.18, 0.08, false, null, 0.0)
	tbl_fl.position = st_pos + Vector3(0.82, 0.86, -0.34)
	add_child(tbl_fl)

	# Angled wooden chair in front-right of strategy table (tanda pemakaian)
	_build_angled_chair(Vector3(3.38, 0.0, -1.05), wood_dark)
	_add_collider(Vector3(0.55, 0.8, 0.55), Vector3(3.38, 0.40, -1.05))

	# Second winged-shield banner (frayed) above strategy table
	_add_box(Vector3(0.85, 0.06, 0.06), Vector3(3.05, 2.38, -HALF_D + 0.09), iron_mat)
	_add_prop_sprite("banner_knight_winged_frayed.png", Vector3(3.05, 2.34, -HALF_D + 0.12), 1.38, "top", false, Color(0.96, 0.98, 1.0, 1.0))

	# ---------------------------------------------------------
	# 6. THREE WALL TORCHES WITH LAYERED ORGANIC FLAME + STRICT 3 OMNI LIGHTS + ADDITIVE FLOOR WASH
	# ---------------------------------------------------------
	var torch_l := _add_room_omni(Vector3(-3.6, 1.90, -1.0), Color(1.0, 0.76, 0.40, 1.0), 1.26, 9.8)
	var torch_c := _add_room_omni(Vector3(0.0, 1.95, -2.0), Color(1.0, 0.78, 0.44, 1.0), 1.36, 10.0)
	var torch_r := _add_room_omni(Vector3(3.5, 1.90, -0.9), Color(1.0, 0.76, 0.42, 1.0), 1.26, 9.8)

	_build_wall_torch(Vector3(-HALF_W + 0.12, 1.48, -1.15), 90.0, iron_mat, wood_dark, torch_l, 1.26)
	_build_wall_torch(Vector3(0.25, 1.56, -HALF_D + 0.14), 0.0, iron_mat, wood_dark, torch_c, 1.36)
	_build_wall_torch(Vector3(HALF_W - 0.12, 1.48, -1.15), -90.0, iron_mat, wood_dark, torch_r, 1.26)
	_add_additive_floor_glow(Vector3(0.0, 0.03, 1.65), Vector2(7.2, 3.6), Color(1.0, 0.80, 0.48, 0.09))

	_spawn_dust_sparks()


func _build_strategy_table(pos: Vector3, wood_mat: Material, iron_mat: Material) -> void:
	_add_box(Vector3(2.30, 0.12, 1.25), pos + Vector3(0.0, 0.76, 0.0), wood_mat)
	for lx in [-0.98, 0.98]:
		for lz in [-0.48, 0.48]:
			_add_box(Vector3(0.14, 0.74, 0.14), pos + Vector3(lx, 0.37, lz), wood_mat)
	_add_box(Vector3(1.88, 0.08, 0.10), pos + Vector3(0.0, 0.22, 0.0), wood_mat)
	_add_box(Vector3(0.14, 0.06, 1.28), pos + Vector3(-1.05, 0.76, 0.0), iron_mat)
	_add_box(Vector3(0.14, 0.06, 1.28), pos + Vector3(1.05, 0.76, 0.0), iron_mat)


func _build_angled_chair(pos: Vector3, wood_mat: Material) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	add_child(ch)
	_add_child_box(ch, Vector3(0.50, 0.08, 0.48), Vector3(0.0, 0.42, 0.0), wood_mat)
	_add_child_box(ch, Vector3(0.50, 0.48, 0.07), Vector3(0.0, 0.68, 0.20), wood_mat)
	for lx in [-0.20, 0.20]:
		for lz in [-0.18, 0.18]:
			_add_child_box(ch, Vector3(0.07, 0.40, 0.07), Vector3(lx, 0.20, lz), wood_mat)


func _build_wall_torch(pos: Vector3, yaw_deg: float, iron_mat: Material, wood_mat: Material, light_ref: OmniLight3D, base_energy: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(h)
	_add_child_box(h, Vector3(0.07, 0.24, 0.05), Vector3(0.0, 0.0, 0.02), iron_mat)
	_add_child_box(h, Vector3(0.06, 0.28, 0.06), Vector3(0.0, 0.10, 0.12), wood_mat, Vector3(24.0, 0.0, 0.0))
	var fl := LayeredOrganicFlame.new()
	fl.configure(0.22, 0.34, 0.12, false, light_ref, base_energy)
	fl.position = Vector3(0.0, 0.22, 0.18)
	h.add_child(fl)


func _add_prop_sprite(fname: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
	var tex := _load_tex(PROP_DIR + fname)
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


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> OmniLight3D:
	if _omni_count >= 3:
		return null
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.25)
	add_child(light)
	_omni_count += 1
	return light


func _add_additive_floor_glow(pos: Vector3, sz: Vector2, col: Color) -> void:
	var glow_tex := _load_tex("res://assets/textures/hd2d/soft_glow.png")
	if glow_tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = glow_tex
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _spawn_dust_sparks() -> void:
	var spark_mat := _mat_solid(Color(1.0, 0.86, 0.56, 0.80), 0.2, 0.0)
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.038, 0.038)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6409
	for _i in range(10):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(0.65, 2.25), rng.randf_range(-3.0, 2.8))
		mi.position = bp
		add_child(mi)
		_dust_motes.append({"node": mi, "base": bp, "phase": rng.randf_range(0.0, TAU)})


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	return _add_child_box(self, size, pos, mat, rot_deg, cast_mode)


func _add_child_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = pos
	body.add_child(cs)
	add_child(body)
