extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Expanded walkable octagonal apothecary tower chamber:
# Exterior narrow leaning tower diameter = ~3.16m; Interior expanded octagonal flat-to-flat diameter = 9.20m (apothem = 4.60m).
const OCT_APOTHEM := 4.60

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _sconce_flames: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _cauldron_light: OmniLight3D = null
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-OCT_APOTHEM + 0.55, -OCT_APOTHEM + 0.55))
	walk_bounds.set_meta(&"max_xz", Vector2(OCT_APOTHEM - 0.55, OCT_APOTHEM - 0.45))

	# Frame the entire octagonal chamber, rear curved shelves & foreground doorway completely free of HUD
	camera_config.set_meta(&"min_cam", Vector2(-0.4, -0.4))
	camera_config.set_meta(&"max_cam", Vector2(0.4, 0.4))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 14.4, 28.0))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.38, -0.35))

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
			sin(_time_elapsed * 0.55 + phase) * 0.16,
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
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.50
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_interior() -> void:
	var side_len: float = 2.0 * OCT_APOTHEM * tan(PI / 8.0)

	# Tahap 13D-1: crisp ~0.5m neutral ashlar interior walls (zero green cast, zero blurry oversized stones!)
	var floor_1x1 := _mat_surf("floor_apothecary_octagon.png", 2.0, 2.0, Color(1.06, 1.04, 1.02, 1.0), 0.94, Color.BLACK, 0.0, true)
	floor_1x1.metallic_specular = 0.0
	var plinth_mat := _mat_surf("stone_knight_exterior.png", 6.0, 1.0, Color(0.58, 0.58, 0.62, 1.0), 0.94)
	var wall_ashlar := _mat_surf("stone_knight_exterior.png", side_len, 2.52, Color(0.66, 0.66, 0.70, 1.0), 0.92)
	var wall_low := _mat_surf("stone_knight_exterior.png", side_len, 0.46, Color(0.60, 0.60, 0.64, 1.0), 0.92)
	var wall_soot := _mat_surf("stone_knight_exterior.png", 2.2, 0.6, Color(0.50, 0.48, 0.48, 1.0), 0.96)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 2.0, Color(0.86, 0.82, 0.78, 1.0), 0.88)
	var wood_warm := _mat_surf("wood_floor_warm.png", 2.2, 1.0, Color(0.84, 0.76, 0.68, 1.0), 0.84)
	var rush_mat := _mat_surf("mat_rush_woven.png", 1.25, 0.64, Color(0.76, 0.72, 0.68, 1.0), 0.98, Color.BLACK, 0.0, true)
	rush_mat.metallic = 0.0
	rush_mat.metallic_specular = 0.0

	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)
	var fire_mat := _mat_solid(Color(1.0, 0.58, 0.18, 1.0), 0.25, 0.0, 0.92, Color(1.0, 0.54, 0.16, 1.0))
	var soot_plate := _mat_solid(Color(0.14, 0.12, 0.11, 1.0), 0.98, 0.0)

	# 1. True Octagonal Stone Floor & Diorama Plinth (flat south edge facing straight +Z toward camera!)
	_build_octagonal_floor_and_plinth(OCT_APOTHEM, floor_1x1, plinth_mat)
	# Matte plank doorway threshold & rush mat at south exit (z = +4.32)
	_add_box(Vector3(1.56, 0.025, 0.72), Vector3(0.0, 0.012, OCT_APOTHEM - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. Octagonal Stone Perimeter Walls (rear/side full 2.52m walls; front SE/S/SW low 0.46m cutaway!)
	_build_octagonal_walls(side_len, wall_ashlar, wall_low, wood_dark, wood_warm, iron_mat, fire_mat)

	# 3. Five Varied Apothecary Bookshelves (Tahap 13D-1: front side shelves straightened cleanly with 3D oak frames!)
	_build_octagonal_wall_shelves(wood_dark)

	# 4. Central Bubbling Cauldron with Shared LayeredOrganicFlame (`kuali berapi di tengah`)
	_build_central_cauldron(wall_soot, soot_plate)

	# 5. Rear-Left Alchemist Mixing Counter (`meja racik`), Hanging Mushrooms & Anti-Slop Props
	_build_mixing_desk_and_anti_slop_props(wood_dark, wood_warm)
	# Tahap 15A anti-slop wear: spilled dark herbal-elixir puddle ring near cauldron + crooked leather grimoire & chalk smudge
	var potion_spill := _mat_solid(Color(0.14, 0.26, 0.20, 1.0), 0.65)
	var tome_plum := _mat_solid(Color(0.32, 0.16, 0.28, 1.0), 0.90)
	var chalk_dust := _mat_solid(Color(0.68, 0.66, 0.62, 1.0), 0.96)
	_add_box(Vector3(0.56, 0.012, 0.44), Vector3(0.92, 0.014, 0.68), potion_spill, Vector3(0.0, 22.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.30, 0.045, 0.22), Vector3(-1.32, 0.028, 1.62), tome_plum, Vector3(0.0, -24.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.38, 0.010, 0.26), Vector3(-1.58, 0.013, 1.38), chalk_dust, Vector3(0.0, 15.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 6. Strictly 3 Room OmniLight3D Shadowless + Additive Floor Wash (zero extra OmniLight3D)
	_cauldron_light = _add_room_omni(Vector3(0.0, 1.20, 0.05), Color(1.0, 0.72, 0.35, 1.0), 1.98, 9.8)
	var cauldron_flame := get_node_or_null("CauldronHearth/CauldronOrganicFlame")
	if cauldron_flame != null and _cauldron_light != null:
		cauldron_flame.set(&"linked_light", _cauldron_light)
		cauldron_flame.set(&"base_light_energy", 1.98)

	_add_room_omni(Vector3(-2.35, 2.08, -1.45), Color(1.0, 0.82, 0.54, 1.0), 1.72, 9.4)
	_add_room_omni(Vector3(2.45, 2.08, -1.25), Color(0.96, 0.88, 0.76, 1.0), 1.56, 9.4)
	_add_additive_floor_glow(Vector3(0.0, 0.03, 0.25), Vector2(6.2, 5.6), Color(1.0, 0.80, 0.50, 0.10))
	_add_additive_floor_glow(Vector3(0.0, 0.03, 2.65), Vector2(5.2, 2.8), Color(0.96, 0.84, 0.62, 0.09))

	_spawn_dust_sparks()


func _build_octagonal_floor_and_plinth(apothem: float, floor_mat: Material, plinth_mat: Material) -> void:
	var r_vert: float = apothem / cos(PI / 8.0)
	var pts := PackedVector2Array()
	for i in range(8):
		var a: float = deg_to_rad(22.5 + float(i) * 45.0)
		pts.append(Vector2(sin(a) * r_vert, cos(a) * r_vert))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8):
		var p0 := pts[i]
		var p1 := pts[(i + 1) % 8]
		# Winding for +Y upward normal: center -> p1 -> p0 when angles go CCW? Check (p0-0)x(p1-0):
		var c_check := Vector3(p0.x, 0.0, p0.y).cross(Vector3(p1.x, 0.0, p1.y))
		var v_a := p0 if c_check.y < 0.0 else p1
		var v_b := p1 if c_check.y < 0.0 else p0
		# In Godot: v_a x v_b points +Y when (B - Center) x (A - Center) -> let's use cross explicitly:
		if Vector3(v_a.x, 0.0, v_a.y).cross(Vector3(v_b.x, 0.0, v_b.y)).y > 0.0:
			var tmp := v_a
			v_a = v_b
			v_b = tmp
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(0.0, 0.0, 0.0))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(v_a.x / 1.5, v_a.y / 1.5)); st.add_vertex(Vector3(v_a.x, 0.0, v_a.y))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(v_b.x / 1.5, v_b.y / 1.5)); st.add_vertex(Vector3(v_b.x, 0.0, v_b.y))

	var fl_mi := MeshInstance3D.new()
	fl_mi.mesh = st.commit()
	fl_mi.material_override = floor_mat
	fl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fl_mi)

	# Heavy darker stone diorama plinth beneath octagon
	var cyl_plinth := CylinderMesh.new()
	cyl_plinth.top_radius = r_vert + 0.35
	cyl_plinth.bottom_radius = r_vert + 0.42
	cyl_plinth.height = 0.64
	cyl_plinth.radial_segments = 8
	var pl_mi := MeshInstance3D.new()
	pl_mi.mesh = cyl_plinth
	pl_mi.material_override = plinth_mat
	pl_mi.position = Vector3(0.0, -0.34, 0.0)
	pl_mi.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	add_child(pl_mi)


func _build_octagonal_walls(
	side_len: float,
	wall_ashlar: Material,
	wall_low: Material,
	wood_dark: Material,
	wood_warm: Material,
	iron_mat: Material,
	fire_mat: Material
) -> void:
	var r_vert: float = OCT_APOTHEM / cos(PI / 8.0)
	var wall_h: float = 2.52
	var low_h: float = 0.46

	# Vertical dark-oak beams at rear/side octagon corners (0..7)
	for vi in range(8):
		var a: float = deg_to_rad(22.5 + float(vi) * 45.0)
		var vx: float = sin(a) * (r_vert + 0.04)
		var vz: float = cos(a) * (r_vert + 0.04)
		var is_rear_corner: bool = vz < 1.95
		var ph: float = wall_h if is_rear_corner else low_h + 0.04
		_add_box(Vector3(0.22, ph, 0.22), Vector3(vx, ph * 0.5, vz), wood_dark)

	# 8 perimeter wall panels: k=0(N), 1(NE), 2(E), 3(SE low), 4(S low+door), 5(SW low), 6(W), 7(NW)
	for k in range(8):
		var phi: float = float(k) * (PI / 4.0)
		var n_out := Vector3(sin(phi), 0.0, -cos(phi))
		var wall_pos := n_out * (OCT_APOTHEM + 0.16)
		var rot_y_rad: float = -phi

		if k in [0, 1, 2, 6, 7]:
			var w_mi := _add_box(Vector3(side_len + 0.14, wall_h, 0.30), Vector3(wall_pos.x, wall_h * 0.5, wall_pos.z), wall_ashlar)
			w_mi.rotation.y = rot_y_rad
			var cap_mi := _add_box(Vector3(side_len + 0.22, 0.14, 0.36), Vector3(wall_pos.x, wall_h + 0.07, wall_pos.z), wood_dark)
			cap_mi.rotation.y = rot_y_rad
		elif k == 4:
			# Low South Cutaway Wall with Centered Entrance Doorway (width = 1.65m at x = 0.0, z = +OCT_APOTHEM)
			var wing_w: float = (side_len - 1.65) * 0.5
			var off_x: float = 0.825 + wing_w * 0.5
			for sx in [-1.0, 1.0]:
				_add_box(Vector3(wing_w + 0.08, low_h, 0.30), Vector3(sx * off_x, low_h * 0.5, OCT_APOTHEM + 0.16), wall_low)
				_add_box(Vector3(wing_w + 0.12, 0.08, 0.34), Vector3(sx * off_x, low_h + 0.04, OCT_APOTHEM + 0.16), wood_dark)
				_add_box(Vector3(0.20, 0.82, 0.28), Vector3(sx * 0.90, 0.41, OCT_APOTHEM + 0.15), wood_dark)
				_add_mini_lantern(Vector3(sx * 0.90, 0.90, OCT_APOTHEM + 0.15), iron_mat, fire_mat)
			_add_box(Vector3(1.62, 0.05, 0.36), Vector3(0.0, 0.025, OCT_APOTHEM + 0.16), wood_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		else:
			# Front-left (SW) & front-right (SE) low cutaway stone segments (unobstructed!)
			var lw_mi := _add_box(Vector3(side_len + 0.14, low_h, 0.30), Vector3(wall_pos.x, low_h * 0.5, wall_pos.z), wall_low)
			lw_mi.rotation.y = rot_y_rad
			var lcap_mi := _add_box(Vector3(side_len + 0.18, 0.08, 0.34), Vector3(wall_pos.x, low_h + 0.04, wall_pos.z), wood_dark)
			lcap_mi.rotation.y = rot_y_rad

		# Airtight collider for every face of the octagon
		var col_body := StaticBody3D.new()
		col_body.position = n_out * (OCT_APOTHEM + 0.35) + Vector3(0.0, 1.5, 0.0)
		col_body.rotation.y = rot_y_rad
		col_body.collision_layer = 1
		col_body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(side_len + 0.45, 3.0, 0.70)
		cs.shape = shape
		col_body.add_child(cs)
		add_child(col_body)

	# Upper Rear Wall Hanging Dried Mushroom & Herb Rafters + Asymmetrical Iron Sconces
	_add_prop_sprite("prop_apoth_mushrooms.png", Vector3(-1.35, 2.38, -OCT_APOTHEM + 0.25), 0.68, "top", false, Color(0.95, 0.93, 0.90, 1.0))
	_add_prop_sprite("prop_apoth_mushrooms.png", Vector3(1.45, 2.32, -OCT_APOTHEM + 0.25), 0.60, "top", false, Color(0.92, 0.90, 0.88, 1.0))
	_add_prop_sprite("prop_hanging_herbs.png", Vector3(-0.35, 2.35, -OCT_APOTHEM + 0.26), 0.56, "top", false, Color(0.92, 0.93, 0.90, 1.0))
	_add_prop_sprite("prop_hanging_herbs.png", Vector3(2.45, 2.26, -3.55), 0.54, "top", false, Color(0.90, 0.92, 0.88, 1.0))

	# Asymmetrical wall sconces (slight height differences) & two high circular interior porthole windows on side walls
	_build_wall_sconce(Vector3(-1.95, 1.88, -OCT_APOTHEM + 0.08), 0.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(1.85, 1.76, -OCT_APOTHEM + 0.08), 0.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(-OCT_APOTHEM + 0.10, 1.62, 0.85), 90.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(OCT_APOTHEM - 0.10, 1.74, 0.65), -90.0, iron_mat, fire_mat)


func _build_octagonal_wall_shelves(wood_dark: Material) -> void:
	# Rear NW (7), N (0), NE (1) angled cleanly along rear walls;
	# Front side W (6) & E (2) straightened cleanly toward camera (+-20 deg) with 3D oak carcase (Tahap 13D-1!)
	var shelf_specs: Array[Dictionary] = [
		{"k": 7, "file": "prop_apoth_shelf_b.png", "flip": false, "h": 1.90, "side": false},
		{"k": 0, "file": "prop_apoth_shelf_c.png", "flip": false, "h": 1.88, "side": false},
		{"k": 1, "file": "prop_apoth_shelf_a.png", "flip": true, "h": 1.86, "side": false},
		{"k": 6, "file": "prop_apoth_shelf_a.png", "flip": false, "h": 1.78, "side": true, "pos": Vector3(-3.78, 0.0, 0.18), "yaw": 18.0},
		{"k": 2, "file": "prop_apoth_shelf_b.png", "flip": true, "h": 1.78, "side": true, "pos": Vector3(3.78, 0.0, 0.18), "yaw": -18.0},
	]
	for spec in shelf_specs:
		var pos: Vector3
		var rot_y: float
		if bool(spec["side"]):
			pos = spec["pos"] as Vector3
			rot_y = deg_to_rad(float(spec["yaw"]))
			# Snug 3D dark-oak shelf back carcase tucked cleanly behind front side shelf sprite
			var back_mi := _add_box(Vector3(1.06, float(spec["h"]) - 0.14, 0.18), pos + Vector3(0.0, (float(spec["h"]) - 0.14) * 0.5, -0.12), wood_dark)
			back_mi.rotation.y = rot_y
		else:
			var k: int = int(spec["k"])
			var phi: float = float(k) * (PI / 4.0)
			var n_out := Vector3(sin(phi), 0.0, -cos(phi))
			pos = n_out * (OCT_APOTHEM - 0.42)
			rot_y = -phi
		var sp := _add_prop_sprite(str(spec["file"]), pos, float(spec["h"]), "bottom", false, Color(0.95, 0.94, 0.92, 1.0))
		if sp != null:
			sp.rotation.y = rot_y
			sp.flip_h = bool(spec["flip"])
		# Collider matching wall shelf footprint
		var col_body := StaticBody3D.new()
		col_body.position = pos + Vector3(0.0, 0.95, 0.0)
		col_body.rotation.y = rot_y
		col_body.collision_layer = 1
		col_body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.46, 1.9, 0.58)
		cs.shape = shape
		col_body.add_child(cs)
		add_child(col_body)


func _build_central_cauldron(soot_stone: Material, soot_plate: Material) -> void:
	var hearth := Node3D.new()
	hearth.name = "CauldronHearth"
	hearth.position = Vector3(0.0, 0.0, -0.25)
	add_child(hearth)

	# Stepped scorched circular stone firepit ring + dark ash bed
	var ring := CylinderMesh.new()
	ring.top_radius = 0.98
	ring.bottom_radius = 1.08
	ring.height = 0.14
	ring.radial_segments = 16
	var r_mi := MeshInstance3D.new()
	r_mi.mesh = ring
	r_mi.material_override = soot_stone
	r_mi.position = Vector3(0.0, 0.07, 0.0)
	hearth.add_child(r_mi)

	var ash := CylinderMesh.new()
	ash.top_radius = 0.80
	ash.bottom_radius = 0.82
	ash.height = 0.04
	ash.radial_segments = 14
	var a_mi := MeshInstance3D.new()
	a_mi.mesh = ash
	a_mi.material_override = soot_plate
	a_mi.position = Vector3(0.0, 0.14, 0.0)
	a_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hearth.add_child(a_mi)

	# Requirement 4: Shared LayeredOrganicFlame crackling directly beneath/in front of bubbling cauldron!
	var flame := LayeredOrganicFlame.new()
	flame.name = "CauldronOrganicFlame"
	flame.position = Vector3(0.0, 0.14, 0.24)
	flame.configure(0.84, 0.50, 0.80, true, null, 1.88)
	hearth.add_child(flame)

	# Hero pixel-art bubbling cast-iron cauldron (positioned cleanly above hearth & flames)
	var cauldron_sp := _add_prop_sprite("prop_apoth_cauldron.png", Vector3(0.0, 0.22, -0.02), 1.16, "bottom", true, Color(0.98, 1.0, 0.98, 1.0))
	if cauldron_sp != null:
		cauldron_sp.shaded = false  # lets emerald liquid glow subtly without glare
	_add_collider(Vector3(1.62, 1.35, 1.62), Vector3(0.0, 0.68, -0.25))


func _build_mixing_desk_and_anti_slop_props(wood_dark: Material, wood_warm: Material) -> void:
	# 1. Rear-Left Alchemist Mixing Counter (`meja racik`, angled slightly along NW bay beside Vespera at (-1.55, -0.58))
	var desk := Node3D.new()
	desk.position = Vector3(-2.35, 0.0, -1.78)
	desk.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	add_child(desk)

	_add_child_box(desk, Vector3(2.25, 0.78, 0.74), Vector3(0.0, 0.39, 0.0), wood_dark)
	_add_child_box(desk, Vector3(2.40, 0.09, 0.84), Vector3(0.0, 0.82, 0.0), wood_warm)
	# Crisp pixel-art mixing tools on desk: mortar & pestle, tilted brass scale, recipe scrolls & potion cluster
	_add_prop_sprite_to(desk, "prop_apoth_mortar_pestle.png", Vector3(-0.76, 0.87, 0.08), 0.36, "bottom", true, Color(0.96, 0.95, 0.94, 1.0))
	_add_prop_sprite_to(desk, "prop_apoth_scrolls.png", Vector3(-0.12, 0.87, 0.04), 0.44, "bottom", true, Color(0.96, 0.95, 0.92, 1.0))
	_add_prop_sprite_to(desk, "prop_apoth_brass_scale.png", Vector3(0.56, 0.87, -0.05), 0.48, "bottom", true, Color(0.98, 0.96, 0.90, 1.0))
	_add_prop_sprite_to(desk, "prop_apoth_bottles_a.png", Vector3(0.98, 0.87, 0.10), 0.40, "bottom", true, Color(0.96, 0.98, 0.96, 1.0))

	var desk_col := StaticBody3D.new()
	desk_col.position = Vector3(-2.35, 0.55, -1.78)
	desk_col.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	desk_col.collision_layer = 1
	desk_col.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.45, 1.1, 0.90)
	cs.shape = sh
	desk_col.add_child(cs)
	add_child(desk_col)

	# 2. Anti-Slop Asymmetrical Floor Clutter & Side Tables:
	#    Front-Left SW corner: low weathered mortar prep bench + books + mortar
	var sw_bench := Vector3(-2.85, 0.0, 2.05)
	_add_box(Vector3(1.28, 0.48, 0.58), sw_bench + Vector3(0.0, 0.24, 0.0), wood_dark, Vector3(0.0, -36.0, 0.0))
	_add_box(Vector3(1.36, 0.07, 0.66), sw_bench + Vector3(0.0, 0.50, 0.0), wood_warm, Vector3(0.0, -36.0, 0.0))
	_add_prop_sprite("prop_apoth_mortar_pestle.png", sw_bench + Vector3(-0.18, 0.54, 0.0), 0.36, "bottom", true, Color(0.95, 0.94, 0.92, 1.0))
	_add_prop_sprite("prop_apoth_books_vials.png", sw_bench + Vector3(0.28, 0.54, 0.08), 0.38, "bottom", true, Color(0.96, 0.94, 0.92, 1.0))
	_add_collider(Vector3(1.35, 0.9, 0.72), sw_bench + Vector3(0.0, 0.45, 0.0))

	#    Front-Right SE corner: mismatched crates/barrel/carboys stack & loose floor bottles
	_add_prop_sprite("prop_apoth_crates_carboys.png", Vector3(2.95, 0.0, 1.98), 1.08, "bottom", true, Color(0.95, 0.94, 0.92, 1.0))
	_add_prop_sprite("prop_apoth_bottles_b.png", Vector3(2.05, 0.0, 2.82), 0.54, "bottom", true, Color(0.96, 0.96, 0.96, 1.0))
	_add_collider(Vector3(1.10, 1.1, 0.95), Vector3(2.95, 0.55, 1.98))

	#    East-Rear floor accent: crooked stack of books + extra carboy beside NE/E shelf gap
	_add_prop_sprite("prop_apoth_bottles_b.png", Vector3(2.45, 0.0, -2.95), 0.58, "bottom", true, Color(0.94, 0.96, 0.95, 1.0))
	_add_prop_sprite("prop_apoth_crates_carboys.png", Vector3(3.45, 0.0, -1.65), 0.92, "bottom", true, Color(0.94, 0.92, 0.90, 1.0))
	_add_collider(Vector3(0.95, 0.95, 0.85), Vector3(3.45, 0.48, -1.65))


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
	return _add_prop_sprite_to(self, fname, pos, height_m, anchor_mode, billboard_y, tint)


func _add_prop_sprite_to(parent: Node3D, fname: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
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
	parent.add_child(sp)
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
	var spark_mat := _mat_solid(Color(0.72, 0.96, 0.80, 0.85), 0.2, 0.0, 1.05, Color(0.54, 0.92, 0.72))
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.042, 0.042)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5058
	for _i in range(12):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-3.6, 3.6), rng.randf_range(0.65, 2.25), rng.randf_range(-3.2, 2.8))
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
