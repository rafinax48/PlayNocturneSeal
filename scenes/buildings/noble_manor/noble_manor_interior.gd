extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"

# Noble Manor House (noble_manor) Tahap 10A — Architectural SHELL ONLY
# NO dining table, NO chairs, NO portraits, NO chandelier, NO study desk/armchair,
# NO standing candelabra, and NO custom Lord Valerian sprite yet (Tahap 10B).
const ROOM_W := 11.00
const ROOM_D := 8.20
const HALF_W := ROOM_W * 0.5   # 5.50
const HALF_D := ROOM_D * 0.5   # 4.10
const WALL_H := 3.10
const WAINSCOT_H := 0.98
const LANDING_Y := 1.92

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-4.90, -2.15))
	walk_bounds.set_meta(&"max_xz", Vector2(4.90, 3.62))

	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 16.2, 34.4))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.02, -0.55))

	_build_interior_shell()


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
	roughness: float = 0.94,
	explicit_uv: Vector2 = Vector2.ZERO
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = explicit_uv if explicit_uv != Vector2.ZERO else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.45
	return m


func _build_interior_shell() -> void:
	# Warm charcoal-umber stone matching exterior (NOT olive, NOT bright tan!)
	var floor_stone := _mat_surf("floor_manor_stone_dark.png", ROOM_W, ROOM_D, Color(0.88, 0.86, 0.84, 1.0), 0.96)
	var carpet_len: float = 7.22  # z = -3.36..+3.86 (meets hearth apron corner & exit cleanly!)
	var carpet_burg := _mat_surf("carpet_manor_burgundy.png", 1.80, carpet_len, Color(0.56, 0.48, 0.52, 1.0), 0.98, Vector2(1.0, carpet_len / 2.0))
	var rush_mat := _mat_surf("mat_rush_woven.png", 2.00, 0.68, Color(0.46, 0.40, 0.38, 1.0), 0.98)

	var wall_stone_n := _mat_surf("stone_manor_dark_warm.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.76, 0.72, 0.70, 1.0), 0.95)
	var wall_stone_s := _mat_surf("stone_manor_dark_warm.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.68, 0.65, 0.63, 1.0), 0.95)
	var stone_trim := _mat_surf("stone_manor_dark_warm.png", 2.0, 0.8, Color(0.86, 0.82, 0.78, 1.0), 0.93)
	var stone_dark_box := _mat_surf("stone_manor_dark_warm.png", 1.8, 1.2, Color(0.42, 0.38, 0.36, 1.0), 0.96)

	var ebony_panel_n := _mat_surf("wood_manor_ebony_panel.png", ROOM_W, WAINSCOT_H, Color(0.98, 0.94, 0.90, 1.0), 0.92)
	var ebony_panel_s := _mat_surf("wood_manor_ebony_panel.png", ROOM_D, WAINSCOT_H, Color(0.90, 0.86, 0.82, 1.0), 0.92)
	var ebony_solid := _mat_surf("wood_manor_ebony_panel.png", 1.6, 1.2, Color(1.06, 0.98, 0.92, 1.0), 0.90)
	var ebony_tread := _mat_surf("wood_manor_ebony_panel.png", 1.2, 0.6, Color(1.28, 1.18, 1.08, 1.0), 0.90)
	var gold_mute := _mat_solid(Color(0.62, 0.52, 0.28, 1.0), 0.44, 0.52)

	var win_warm := _mat_surf("window_leaded_glass.png", 1.0, 1.0, Color(0.88, 0.72, 0.48, 1.0), 0.30, Vector2(1.0, 1.8))
	win_warm.emission_enabled = true
	win_warm.emission = Color(0.92, 0.58, 0.24, 1.0)
	win_warm.emission_energy_multiplier = 0.26

	# ---------------------------------------------------------
	# 1. FLOOR & BURGUNDY RUNNER (ZERO debug boxes!)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), stone_dark_box)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Desaturated burgundy runner connects cleanly from hearth apron (-3.36) to exit mat (+3.86)
	_add_box(Vector3(1.80, 0.018, carpet_len), Vector3(0.0, 0.009, 0.25), carpet_burg, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.00, 0.022, 0.68), Vector3(0.0, 0.011, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. WALLS, EBONY LINENFOLD WAINSCOT, GOTHIC PIERS & CORBELS
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_cy: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W + 0.32, WAINSCOT_H, 0.28), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.12), ebony_panel_n)
	_add_box(Vector3(ROOM_W + 0.32, upper_h, 0.28), Vector3(0.0, upper_cy, -HALF_D - 0.12), wall_stone_n)
	_add_box(Vector3(ROOM_W + 0.36, 0.10, 0.34), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.06), ebony_tread)
	_add_box(Vector3(ROOM_W + 0.42, 0.16, 0.42), Vector3(0.0, WALL_H + 0.04, -HALF_D - 0.04), stone_trim)

	# West & East walls
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.12)
		_add_box(Vector3(0.28, WAINSCOT_H, ROOM_D + 0.32), Vector3(wx, WAINSCOT_H * 0.5, 0.0), ebony_panel_s)
		_add_box(Vector3(0.28, upper_h, ROOM_D + 0.32), Vector3(wx, upper_cy, 0.0), wall_stone_s)
		_add_box(Vector3(0.34, 0.10, ROOM_D + 0.36), Vector3(sx * (HALF_W + 0.06), WAINSCOT_H, 0.0), ebony_tread)
		_add_box(Vector3(0.42, 0.16, ROOM_D + 0.42), Vector3(sx * (HALF_W + 0.04), WALL_H + 0.04, 0.0), stone_trim)

	# Engaged Gothic stone wall piers + ebony corbel brackets
	for px in [-5.24, -3.22, -0.10, 1.48, 5.24]:
		_add_box(Vector3(0.26, WALL_H - 0.06, 0.22), Vector3(px, (WALL_H - 0.06) * 0.5, -HALF_D + 0.04), stone_trim)
		_add_box(Vector3(0.34, 0.18, 0.30), Vector3(px, WALL_H - 0.18, -HALF_D + 0.10), ebony_solid)
	for sx in [-1.0, 1.0]:
		for pz in [-2.85, -0.20, 2.75]:
			_add_box(Vector3(0.22, WALL_H - 0.06, 0.26), Vector3(sx * (HALF_W - 0.04), (WALL_H - 0.06) * 0.5, pz), stone_trim)
			_add_box(Vector3(0.30, 0.18, 0.34), Vector3(sx * (HALF_W - 0.10), WALL_H - 0.18, pz), ebony_solid)

	# 2 West Gothic lancet pointed-arch windows
	for wz in [-1.55, 1.25]:
		_add_gothic_lancet_window(Vector3(-HALF_W + 0.02, 1.12, wz), 90.0, Vector2(0.72, 1.56), stone_trim, win_warm)

	# Wide East mullioned bay alcove window framing Lord Valerian's study corner
	_add_east_bay_alcove(Vector3(HALF_W - 0.02, 1.04, 1.55), stone_trim, ebony_solid, win_warm)

	# ---------------------------------------------------------
	# 3. BUILT-IN MONUMENTAL GOTHIC FIREPLACE (NW: x = -1.65, z = -3.86)
	# ---------------------------------------------------------
	_build_gothic_fireplace(Vector3(-1.65, 0.0, -3.86), stone_trim, stone_dark_box, ebony_solid, ebony_tread, gold_mute)

	# ---------------------------------------------------------
	# 4. BUILT-IN GRAND DECORATIVE STAIRCASE (NE: x = +1.65..+5.25, BLOKIR!)
	# ---------------------------------------------------------
	_build_grand_staircase(ebony_solid, ebony_tread, carpet_burg, stone_trim, gold_mute)

	# ---------------------------------------------------------
	# 5. LOW SOUTH CUTAWAY WALL (0.44m) + OPEN 2.00m EXIT DOORWAY
	# ---------------------------------------------------------
	var seg_w: float = HALF_W - 1.00
	for sx in [-1.0, 1.0]:
		var seg_cx: float = sx * (1.00 + seg_w * 0.5)
		_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(seg_cx, 0.22, HALF_D + 0.04), stone_dark_box)
		_add_box(Vector3(seg_w + 0.06, 0.08, 0.34), Vector3(seg_cx, 0.46, HALF_D + 0.04), ebony_tread)
		_add_box(Vector3(0.28, 0.62, 0.36), Vector3(sx * 1.14, 0.31, HALF_D + 0.04), stone_trim)
		_add_box(Vector3(0.36, 0.08, 0.42), Vector3(sx * 1.14, 0.64, HALF_D + 0.04), ebony_tread)

	# ---------------------------------------------------------
	# 6. STRICT 3 SHADOWLESS OMNILIGHT3Ds (hearth, center hall, east stair/study fill)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(-1.65, 1.45, -2.55), Color(1.0, 0.72, 0.40, 1.0), 1.35, 9.0, 1.20))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.45, 0.45), Color(0.92, 0.86, 0.76, 1.0), 0.98, 10.8, 1.18))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(3.25, 2.15, -0.45), Color(0.94, 0.84, 0.68, 1.0), 1.25, 9.8, 1.18))


func _build_gothic_fireplace(pos: Vector3, stone_trim: Material, firebox_mat: Material, ebony_solid: Material, ebony_tread: Material, gold_mute: Material) -> void:
	# Projecting dark hearth slab apron (carpet meets south edge at z = -3.15)
	_add_box(Vector3(2.48, 0.14, 0.96), pos + Vector3(0.0, 0.07, 0.32), stone_trim)
	# Side chimney piers + thick tapering upper chimney breast
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.56, 1.62, 0.56), pos + Vector3(sx * 0.92, 0.81, 0.0), stone_trim)
	_add_box(Vector3(2.40, 1.48, 0.52), pos + Vector3(0.0, 2.36, -0.02), stone_trim)
	# Deep charred firebox recess
	_add_box(Vector3(1.30, 1.18, 0.26), pos + Vector3(0.0, 0.73, -0.14), firebox_mat)
	# Pointed Gothic arch lintel hood
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.84, 0.16, 0.22), pos + Vector3(sx * 0.34, 1.24, 0.22), stone_trim, Vector3(0.0, 0.0, -sx * 24.0))
	# Carved ebony mantelpiece shelf + subtle tarnished-gold shield plaque on chimney breast
	_add_box(Vector3(2.58, 0.14, 0.68), pos + Vector3(0.0, 1.66, 0.08), ebony_tread)
	_add_box(Vector3(0.58, 0.66, 0.10), pos + Vector3(0.0, 2.38, 0.26), ebony_solid)
	_add_box(Vector3(0.36, 0.42, 0.06), pos + Vector3(0.0, 2.38, 0.30), gold_mute)

	# Active LayeredOrganicFlame inside hearth firebox (NO extra OmniLight!)
	var flame := LayeredOrganicFlame.new()
	flame.configure(0.82, 0.78, 0.38, false, null, 0.0)
	flame.position = pos + Vector3(0.0, 0.32, 0.06)
	add_child(flame)

	# Solid collider covering hearth & chimney apron
	_add_collider(Vector3(2.56, 2.4, 1.06), pos + Vector3(0.0, 1.2, 0.28))


func _build_grand_staircase(ebony_solid: Material, ebony_tread: Material, carpet_burg: Material, stone_trim: Material, gold_mute: Material) -> void:
	# Rear-only decorative landing (y = 1.92m, x = +1.65..+5.38, z = -4.10..-2.85)
	_add_box(Vector3(3.74, 0.16, 1.25), Vector3(3.52, LANDING_Y - 0.08, -3.475), ebony_solid)
	_add_box(Vector3(3.78, 0.16, 0.18), Vector3(3.52, LANDING_Y - 0.08, -2.86), ebony_tread)
	for cx in [1.78, 5.18]:
		_add_box(Vector3(0.24, LANDING_Y - 0.16, 0.24), Vector3(cx, (LANDING_Y - 0.16) * 0.5, -2.92), stone_trim)
	# Landing balustrade along z = -2.88
	_add_box(Vector3(3.70, 0.08, 0.14), Vector3(3.52, LANDING_Y + 0.58, -2.88), ebony_tread)
	for bi in range(11):
		var bx: float = lerpf(1.76, 5.24, float(bi) / 10.0)
		var is_newel: bool = (bi == 0 or bi == 10)
		_add_box(Vector3(0.13 if is_newel else 0.06, 0.62 if is_newel else 0.50, 0.13 if is_newel else 0.06), Vector3(bx, LANDING_Y + 0.29, -2.88), ebony_solid)

	# 10 solid ascending ebony steps running east->up-landing (x = +1.75..+5.20, z = -2.85..-2.15)
	var step_n: int = 10
	for si in range(step_n):
		var t: float = float(si + 1) / float(step_n)
		var sx: float = lerpf(1.82, 5.08, t)
		var sy: float = LANDING_Y * t
		_add_box(Vector3(0.32, sy, 0.72), Vector3(sx, sy * 0.5, -2.50), ebony_solid)
		_add_box(Vector3(0.36, 0.055, 0.76), Vector3(sx - 0.015, sy - 0.02, -2.50), ebony_tread)
		# Thin burgundy runner strip climbing the grand stairs
		_add_box(Vector3(0.30, 0.025, 0.34), Vector3(sx - 0.01, sy + 0.012, -2.50), carpet_burg)
		# Vertical ebony baluster along south stair edge
		_add_box(Vector3(0.055, 0.62, 0.055), Vector3(sx, sy + 0.31, -2.14), ebony_solid)

	# Bottom & top newel posts with tarnished-gold finial orbs + sloped handrail
	_add_box(Vector3(0.16, 0.96, 0.16), Vector3(1.66, 0.48, -2.14), ebony_solid)
	_add_box(Vector3(0.14, 0.14, 0.14), Vector3(1.66, 1.00, -2.14), gold_mute)
	_add_box(Vector3(0.16, 0.74, 0.16), Vector3(5.22, LANDING_Y + 0.37, -2.14), ebony_solid)
	_add_box(Vector3(0.14, 0.14, 0.14), Vector3(5.22, LANDING_Y + 0.78, -2.14), gold_mute)

	var r_dx: float = 5.22 - 1.66
	var r_dy: float = (LANDING_Y + 0.62) - 0.88
	var r_len: float = sqrt(r_dx * r_dx + r_dy * r_dy) + 0.12
	var r_ang: float = rad_to_deg(atan2(r_dy, r_dx))
	_add_box(
		Vector3(r_len, 0.085, 0.11),
		Vector3((1.66 + 5.22) * 0.5, (0.88 + LANDING_Y + 0.62) * 0.5, -2.14),
		ebony_tread,
		Vector3(0.0, 0.0, r_ang)
	)

	# Strictly block players from climbing the decorative grand staircase at ground level
	BuildingStandards.add_nonwalkable_stair_blocker(self, Vector3(3.46, 0.95, -2.50), Vector3(3.72, 1.90, 0.92))


func _add_gothic_lancet_window(pos: Vector3, yaw_deg: float, sz: Vector2, trim_mat: Material, glass_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(sz.x + 0.24, 0.10, 0.18), Vector3(0.0, 0.0, 0.05), trim_mat)
	for sx in [-1.0, 1.0]:
		_add_box_to(holder, Vector3(0.11, sz.y - 0.28, 0.14), Vector3(sx * (sz.x * 0.5 + 0.05), (sz.y - 0.28) * 0.5, 0.04), trim_mat)
		_add_box_to(holder, Vector3(0.48, 0.11, 0.16), Vector3(sx * 0.18, sz.y - 0.10, 0.05), trim_mat, Vector3(0.0, 0.0, -sx * 44.0))
	_add_box_to(holder, Vector3(sz.x, sz.y - 0.22, 0.04), Vector3(0.0, (sz.y - 0.22) * 0.5 + 0.02, 0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _add_east_bay_alcove(pos: Vector3, trim_mat: Material, ebony_mat: Material, glass_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(1.88, 0.12, 0.26), Vector3(0.0, 0.0, 0.06), trim_mat)
	_add_box_to(holder, Vector3(1.88, 0.14, 0.28), Vector3(0.0, 1.62, 0.06), ebony_mat)
	for mx in [-0.88, -0.28, 0.28, 0.88]:
		_add_box_to(holder, Vector3(0.11, 1.60, 0.18), Vector3(mx, 0.80, 0.05), trim_mat)
	_add_box_to(holder, Vector3(1.68, 1.54, 0.04), Vector3(0.0, 0.80, 0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _add_collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)
	add_child(body)


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	return _add_box_to(self, size, pos, mat, rot_deg, shadow_mode)


func _add_box_to(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = shadow_mode
	parent.add_child(mi)
	return mi
