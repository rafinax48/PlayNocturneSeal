extends Node3D

signal interacted(npc: Node3D)

const NPC_SPRITES := {
	&"blacksmith": "res://assets/sprites/npcs/blacksmith.png",
	&"weapon_merchant": "res://assets/sprites/npcs/weapon_merchant.png",
	&"alchemist": "res://assets/sprites/npcs/alchemist.png",
	&"guildmaster": "res://assets/sprites/npcs/guildmaster.png",
	&"royal_guard": "res://assets/sprites/npcs/royal_guard.png",
	&"town_bard": "res://assets/sprites/npcs/town_bard.png",
	&"tavern_cashier": "res://assets/sprites/npcs/tavern_cashier.png",
	&"tavern_server": "res://assets/sprites/npcs/tavern_server.png",
	&"baker_girl": "res://assets/sprites/npcs/baker_girl.png",
	&"market_merchant": "res://assets/sprites/npcs/market_merchant.png",
	&"librarian_boy": "res://assets/sprites/npcs/librarian_boy.png",
	&"noble_elder": "res://assets/sprites/npcs/noble_elder.png",
	&"botanist_nona": "res://assets/sprites/npcs/botanist_nona.png",
	&"artisan_mira": "res://assets/sprites/npcs/artisan_mira.png",
	&"villager_male_1": "res://assets/sprites/npcs/villager_male_1.png",
	&"villager_male_2": "res://assets/sprites/npcs/villager_male_2.png",
	&"villager_male_3": "res://assets/sprites/npcs/villager_male_3.png",
	&"villager_female_1": "res://assets/sprites/npcs/villager_female_1.png",
	&"villager_female_2": "res://assets/sprites/npcs/villager_female_2.png",
	&"villager_female_3": "res://assets/sprites/npcs/villager_female_3.png",
	&"child_play_1": "res://assets/sprites/npcs/child_play_1.png",
	&"child_play_2": "res://assets/sprites/npcs/child_play_2.png",
	&"child_walk": "res://assets/sprites/npcs/child_walk.png",
}

const PORTAL_VORTEX_SHADER := "res://assets/shaders/shrine_portal_vortex.gdshader"
const PORTAL_GROUND_RUNE_SHADER := "res://assets/shaders/portal_ground_rune.gdshader"
const PORTAL_SPARKS_SHADER := "res://assets/shaders/portal_sparks_mm.gdshader"
const GUARD_RIM_SHADER := "res://assets/shaders/npc_guard_rim.gdshader"
const PORTAL_STONE_ALBEDO := "res://assets/textures/hd2d/town_env/wall_fortress_ashlar.png"
const CASTLE_STONE_ALBEDO := "res://assets/textures/hd2d/castle_stone_albedo.png"
const CASTLE_STONE_NORMAL := "res://assets/textures/hd2d/castle_stone_normal.png"
const SOFT_GLOW_TEX := "res://assets/textures/hd2d/soft_glow.png"

@export var npc_name: String = "NPC"
@export var npc_role: String = "Citizen"
@export var sprite_key: StringName = &"royal_guard"
@export var interaction_mode: StringName = &"dialogue"
@export var dialogue_id: String = "royal_guard"
@export var is_gate: bool = false
@export var is_door: bool = false
@export var door_label_y_override: float = -1.0
@export var door_label_z_override: float = 0.0
@export var building_id: StringName = &""
@export var door_prompt_text: String = "[E] Masuk"
@export var accent_color: Color = Color(0.98, 0.82, 0.42, 1.0)
@export var wander_points: Array[Vector3] = []
@export var sprite_height_m: float = 1.68
@export var is_singing: bool = false
@export var is_playing_child: bool = false

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var name_label: Label3D = $NameLabel
@onready var prompt_label: Label3D = $PromptLabel

var _is_highlighted: bool = false
var _player_in_range: bool = false
var _wp_index: int = 0
var _pause_timer: float = 0.0
var _pulse_time: float = 0.0

var _door_ring: MeshInstance3D = null
var _gate_light: OmniLight3D = null
var _proximity_area: Area3D = null
var _music_notes: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(&"lobby_interactable")
	name_label.text = "%s\n[%s]" % [npc_name, npc_role]
	name_label.modulate = accent_color
	name_label.modulate.a = 0.0
	name_label.fixed_size = true
	name_label.pixel_size = 0.00052
	name_label.font_size = 19
	name_label.visible = false

	prompt_label.fixed_size = true
	prompt_label.pixel_size = 0.00052
	prompt_label.font_size = 18
	prompt_label.visible = false

	if is_gate:
		prompt_label.text = "[E] Masuk Gerbang"
		name_label.position.y = 4.92
		prompt_label.position.y = 5.48
	elif is_door:
		prompt_label.text = door_prompt_text
		if interaction_mode == &"exit_building":
			name_label.position.y = 0.65
			prompt_label.position.y = 1.08
		else:
			var base_y: float = door_label_y_override if door_label_y_override >= 0.0 else 2.75
			name_label.position.y = base_y
			prompt_label.position.y = base_y + 0.44
			name_label.position.z = door_label_z_override
			prompt_label.position.z = door_label_z_override
	else:
		prompt_label.text = "[E] Bicara / Buka"
		name_label.position.y = sprite_height_m + 0.32
		prompt_label.position.y = sprite_height_m + 0.77

	_setup_proximity_area()
	_setup_visuals()
	if wander_points.size() >= 2 and global_position.distance_to(wander_points[0]) < 0.35:
		_wp_index = 1


func _setup_proximity_area() -> void:
	_proximity_area = Area3D.new()
	_proximity_area.name = "ProximityArea"
	_proximity_area.collision_layer = 0
	_proximity_area.collision_mask = 1
	_proximity_area.monitoring = true
	_proximity_area.monitorable = false

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3.6 if is_gate else 2.65
	col.shape = sphere
	col.position = Vector3(0.0, 0.8, 0.0)
	_proximity_area.add_child(col)
	add_child(_proximity_area)

	_proximity_area.body_entered.connect(_on_proximity_body_entered)
	_proximity_area.body_exited.connect(_on_proximity_body_exited)


func _on_proximity_body_entered(body: Node3D) -> void:
	if body != null and body.is_in_group(&"lobby_player"):
		_player_in_range = true


func _on_proximity_body_exited(body: Node3D) -> void:
	if body != null and body.is_in_group(&"lobby_player"):
		_player_in_range = false


func _load_texture_safe(res_path: String, min_width: int = 32) -> Texture2D:
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex != null and tex.get_width() >= min_width:
		return tex
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return tex


func _setup_contact_shadow() -> void:
	var glow_tex := _load_texture_safe(SOFT_GLOW_TEX, 16)
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.01, 0.01, 0.03, 0.65)
	if glow_tex != null:
		sh_mat.albedo_texture = glow_tex
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(1.05, 0.72)

	var shadow_mi := MeshInstance3D.new()
	shadow_mi.name = "ContactShadow"
	shadow_mi.mesh = quad
	shadow_mi.material_override = sh_mat
	shadow_mi.position = Vector3(0.0, 0.025, 0.0)
	shadow_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_mi)


func _setup_visuals() -> void:
	if is_gate:
		sprite.visible = false
		_build_gate_portal()
		return
	if is_door:
		sprite.visible = false
		_build_door_marker()
		return

	var path: String = str(NPC_SPRITES.get(sprite_key, NPC_SPRITES[&"royal_guard"]))
	var tex := _load_texture_safe(path, 128)
	if tex == null:
		return

	var fw: int = maxi(1, tex.get_width() / 2)
	var fh: int = maxi(1, tex.get_height())

	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 3.0)
	sf.set_animation_loop(&"idle", true)

	for col in 2:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * fw, 0, fw, fh)
		sf.add_frame(&"idle", atlas)

	sprite.sprite_frames = sf
	sprite.pixel_size = sprite_height_m / float(fh)
	sprite.position.y = sprite_height_m * 0.5
	sprite.modulate = Color(0.84, 0.83, 0.86, 1.0)
	if sprite_key == &"royal_guard":
		var rim_sh := load(GUARD_RIM_SHADER) as Shader
		if rim_sh != null:
			var rmat := ShaderMaterial.new()
			rmat.shader = rim_sh
			rmat.set_shader_parameter("sprite_tex", tex)
			rmat.set_shader_parameter("tint_color", Color(0.96, 0.94, 0.92, 1.0))
			rmat.set_shader_parameter("ambient_floor", Vector3(0.36, 0.34, 0.38))
			rmat.set_shader_parameter("rim_color", Vector3(0.95, 0.78, 0.52))
			rmat.set_shader_parameter("rim_strength", 0.58)
			sprite.material_override = rmat
	sprite.play(&"idle")
	_setup_contact_shadow()
	if is_singing:
		_setup_singing_notes()


func _setup_singing_notes() -> void:
	var glyphs := ["♪", "♫", "♪"]
	for i in glyphs.size():
		var lbl := Label3D.new()
		lbl.text = glyphs[i]
		lbl.font_size = 24
		lbl.pixel_size = 0.0085
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(0.98, 0.88, 0.46, 0.92)
		lbl.outline_size = 5
		lbl.outline_modulate = Color(0.12, 0.08, 0.22, 0.85)
		lbl.no_depth_test = false
		add_child(lbl)
		_music_notes.append({
			"node": lbl,
			"phase": float(i) * (TAU / 3.0),
			"x_off": (float(i) - 1.0) * 0.38,
		})


func _build_door_marker() -> void:
	# Doorway is already marked cleanly by lanterns and proximity labels; omit emissive 3D cube marker
	_door_ring = null


func _portal_add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2, n: Vector3) -> void:
	if (p2 - p0).cross(p1 - p0).dot(n) >= 0.0:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
	else:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)


func _portal_add_box(st: SurfaceTool, size: Vector3, center: Vector3, rot_deg: Vector3 = Vector3.ZERO, tile_m: float = 2.0) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	var faces: Array[Array] = [
		[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(0, 0, 1), size.x / tile_m, size.y / tile_m],
		[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(0, 0, -1), size.x / tile_m, size.y / tile_m],
		[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(1, 0, 0), size.z / tile_m, size.y / tile_m],
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-1, 0, 0), size.z / tile_m, size.y / tile_m],
		[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(0, 1, 0), size.x / tile_m, size.z / tile_m],
		[Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3(0, -1, 0), size.x / tile_m, size.z / tile_m],
	]
	for f in faces:
		var p0: Vector3 = center + b * (f[0] as Vector3)
		var p1: Vector3 = center + b * (f[1] as Vector3)
		var p2: Vector3 = center + b * (f[2] as Vector3)
		var p3: Vector3 = center + b * (f[3] as Vector3)
		var n: Vector3 = (b * (f[4] as Vector3)).normalized()
		var u: float = float(f[5])
		var v: float = float(f[6])
		_portal_add_quad(st, p0, p1, p2, p3, Vector2(0.0, v), Vector2(u, v), Vector2(u, 0.0), Vector2(0.0, 0.0), n)


func _portal_add_oct_prism(st: SurfaceTool, r_bot: float, r_top: float, y_bot: float, y_top: float, center_xz: Vector2 = Vector2.ZERO, sides: int = 8) -> void:
	var c_top := Vector3(center_xz.x, y_top, center_xz.y)
	var rot0: float = PI / float(sides)
	for i in sides:
		var a0: float = float(i) / float(sides) * TAU + rot0
		var a1: float = float(i + 1) / float(sides) * TAU + rot0
		var b0 := Vector3(center_xz.x + cos(a0) * r_bot, y_bot, center_xz.y + sin(a0) * r_bot)
		var b1 := Vector3(center_xz.x + cos(a1) * r_bot, y_bot, center_xz.y + sin(a1) * r_bot)
		var t0 := Vector3(center_xz.x + cos(a0) * r_top, y_top, center_xz.y + sin(a0) * r_top)
		var t1 := Vector3(center_xz.x + cos(a1) * r_top, y_top, center_xz.y + sin(a1) * r_top)
		var am: float = (a0 + a1) * 0.5
		var n := Vector3(cos(am), 0.0, sin(am)).normalized()
		var uw: float = b0.distance_to(b1) / 2.0
		var vh: float = (y_top - y_bot) / 2.0
		_portal_add_quad(st, b0, b1, t1, t0, Vector2(0.0, vh), Vector2(uw, vh), Vector2(uw, 0.0), Vector2(0.0, 0.0), n)
		# Top cap triangle
		if (t1 - c_top).cross(t0 - c_top).dot(Vector3.UP) >= 0.0:
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(c_top)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5 + cos(a0) * r_top * 0.25, 0.5 + sin(a0) * r_top * 0.25)); st.add_vertex(t0)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5 + cos(a1) * r_top * 0.25, 0.5 + sin(a1) * r_top * 0.25)); st.add_vertex(t1)
		else:
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(c_top)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5 + cos(a1) * r_top * 0.25, 0.5 + sin(a1) * r_top * 0.25)); st.add_vertex(t1)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5 + cos(a0) * r_top * 0.25, 0.5 + sin(a0) * r_top * 0.25)); st.add_vertex(t0)


func _build_gate_portal() -> void:
	# Tahap 17B-Portal: Complete 3D Gothic-Runic Stone Archway (net -7 DC vs old 12 boxes!),
	# separate 64x64 pixel ground rune circle, quantized pixel vortex, 28-spark MultiMesh & pulsing existing OmniLight (0 new lights!)
	var stone_mat := StandardMaterial3D.new()
	var stone_tex := _load_texture_safe(PORTAL_STONE_ALBEDO, 32)
	if stone_tex == null:
		stone_tex = _load_texture_safe(CASTLE_STONE_ALBEDO, 32)
	if stone_tex != null:
		stone_mat.albedo_texture = stone_tex
		stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stone_mat.albedo_color = Color(0.84, 0.80, 0.86, 1.0)
	stone_mat.roughness = 0.84

	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.68, 0.46, 0.92, 1.0)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.64, 0.36, 0.96, 1.0)
	rune_mat.emission_energy_multiplier = 1.25
	rune_mat.roughness = 0.34

	var st_stone := SurfaceTool.new()
	st_stone.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Two-tier stepped octagonal stone dais (y=0.00..0.24 m)
	_portal_add_oct_prism(st_stone, 2.46, 2.38, 0.00, 0.13, Vector2.ZERO, 8)
	_portal_add_oct_prism(st_stone, 2.04, 1.98, 0.13, 0.24, Vector2.ZERO, 8)

	# 2. Carved fluted Gothic stone piers at x = +-1.48 m (bases, recessed pilasters, capitals)
	for sx in [-1.0, 1.0]:
		var px: float = sx * 1.48
		# Stepped base plinth
		_portal_add_box(st_stone, Vector3(0.76, 0.34, 0.78), Vector3(px, 0.41, 0.0))
		_portal_add_box(st_stone, Vector3(0.64, 0.16, 0.68), Vector3(px, 0.66, 0.0))
		# Main carved shaft + twin vertical buttress ribs
		_portal_add_box(st_stone, Vector3(0.52, 1.68, 0.56), Vector3(px, 1.56, 0.0))
		_portal_add_box(st_stone, Vector3(0.14, 1.66, 0.66), Vector3(px - 0.19, 1.56, 0.0))
		_portal_add_box(st_stone, Vector3(0.14, 1.66, 0.66), Vector3(px + 0.19, 1.56, 0.0))
		# Carved stone capital supporting the arch springer
		_portal_add_box(st_stone, Vector3(0.66, 0.16, 0.70), Vector3(px, 2.42, 0.0))
		_portal_add_box(st_stone, Vector3(0.74, 0.14, 0.78), Vector3(px, 2.55, 0.0))

		# Flanking stepped stone brazier pedestals at (+-2.15, 0.0, 0.48) — 0 new OmniLights!
		var bx: float = sx * 2.15
		_portal_add_oct_prism(st_stone, 0.40, 0.34, 0.00, 0.22, Vector2(bx, 0.48), 8)
		_portal_add_oct_prism(st_stone, 0.25, 0.22, 0.22, 0.76, Vector2(bx, 0.48), 8)
		_portal_add_oct_prism(st_stone, 0.24, 0.38, 0.76, 0.94, Vector2(bx, 0.48), 8)

	# 3. True 3D Gothic Pointed Arch (9 radial stone voussoir blocks curving up to y=3.92 m!)
	var arch_pts: Array[Array] = [
		[-1.44, 2.74, 14.0],
		[-1.30, 3.08, 30.0],
		[-1.06, 3.38, 46.0],
		[-0.74, 3.64, 62.0],
		[-0.38, 3.82, 74.0],
		[0.38, 3.82, -74.0],
		[0.74, 3.64, -62.0],
		[1.06, 3.38, -46.0],
		[1.30, 3.08, -30.0],
		[1.44, 2.74, -14.0],
	]
	for ap in arch_pts:
		var ax: float = float(ap[0])
		var ay: float = float(ap[1])
		var arot: float = float(ap[2])
		_portal_add_box(st_stone, Vector3(0.46, 0.44, 0.64), Vector3(ax, ay, 0.0), Vector3(0.0, 0.0, arot))
		# Outer stone hood-molding ridge
		var out_dir := Vector2(ax, ay - 2.35).normalized()
		_portal_add_box(st_stone, Vector3(0.14, 0.46, 0.74), Vector3(ax + out_dir.x * 0.24, ay + out_dir.y * 0.24, 0.0), Vector3(0.0, 0.0, arot))

	# 4. Protruding Gothic Moon-Seal Keystone at arch apex (y=3.96 m) + stepped spire finial
	_portal_add_box(st_stone, Vector3(0.56, 0.62, 0.78), Vector3(0.0, 3.96, 0.02))
	_portal_add_box(st_stone, Vector3(0.36, 0.26, 0.56), Vector3(0.0, 4.34, 0.0))
	_portal_add_box(st_stone, Vector3(0.16, 0.28, 0.24), Vector3(0.0, 4.56, 0.0))

	var arch_mi := MeshInstance3D.new()
	arch_mi.name = "PortalStoneArch"
	arch_mi.mesh = st_stone.commit()
	arch_mi.material_override = stone_mat
	arch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(arch_mi)

	# 5. Merged Emissive Carved Runes, Keystone Moon Seal & Brazier Embers (1 mesh, cast_shadow = OFF!)
	var st_rune := SurfaceTool.new()
	st_rune.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		var px: float = sx * 1.48
		# 4 recessed glowing rune inlays running vertically up each pier face
		for ri in 4:
			var ry: float = 0.92 + float(ri) * 0.38
			_portal_add_box(st_rune, Vector3(0.11, 0.22, 0.04), Vector3(px, ry, 0.29))
		# Brazier glowing arcane crystal flame (tiered, no OmniLight!)
		_portal_add_oct_prism(st_rune, 0.24, 0.19, 0.91, 0.97, Vector2(sx * 2.15, 0.48), 8)
		_portal_add_oct_prism(st_rune, 0.16, 0.08, 0.97, 1.12, Vector2(sx * 2.15, 0.48), 6)
		_portal_add_oct_prism(st_rune, 0.08, 0.02, 1.12, 1.25, Vector2(sx * 2.15, 0.48), 6)
	# Keystone crescent moon sigil (3 angled pixel-crisp luminous bars forming crescent on front face!)
	_portal_add_box(st_rune, Vector3(0.10, 0.26, 0.05), Vector3(-0.08, 3.96, 0.42))
	_portal_add_box(st_rune, Vector3(0.20, 0.08, 0.05), Vector3(0.00, 4.08, 0.42), Vector3(0.0, 0.0, -18.0))
	_portal_add_box(st_rune, Vector3(0.20, 0.08, 0.05), Vector3(0.00, 3.84, 0.42), Vector3(0.0, 0.0, 18.0))

	var rune_mi := MeshInstance3D.new()
	rune_mi.name = "PortalRunesAndBraziers"
	rune_mi.mesh = st_rune.commit()
	rune_mi.material_override = rune_mat
	rune_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rune_mi)

	# 6. Vertical Pixel-Art Quantized Gothic Arch Vortex
	var vortex_mat := ShaderMaterial.new()
	vortex_mat.shader = load(PORTAL_VORTEX_SHADER) as Shader
	var veil := QuadMesh.new()
	veil.size = Vector2(2.68, 3.48)
	var veil_mi := MeshInstance3D.new()
	veil_mi.name = "PortalVortex"
	veil_mi.mesh = veil
	veil_mi.material_override = vortex_mat
	veil_mi.position = Vector3(0.0, 1.98, 0.0)
	veil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil_mi)

	# 7. Separate 64x64 Pixel-Art Ground Arcane Rune Circle on the stepped dais
	var rune_floor_mat := ShaderMaterial.new()
	rune_floor_mat.shader = load(PORTAL_GROUND_RUNE_SHADER) as Shader
	var floor_disc := QuadMesh.new()
	floor_disc.size = Vector2(3.56, 3.56)
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "PortalGroundRune"
	floor_mi.mesh = floor_disc
	floor_mi.material_override = rune_floor_mat
	floor_mi.position = Vector3(0.0, 0.258, 0.0)
	floor_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	# 8. Rising Arcane Rune Sparks & Brazier Embers (1 MultiMeshInstance3D, 28 instances, cast_shadow = OFF)
	var sq := QuadMesh.new()
	sq.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = sq
	mm.instance_count = 28
	mm.custom_aabb = AABB(Vector3(-2.6, 0.0, -1.2), Vector3(5.2, 4.4, 2.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 17092026
	for i in 16:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(i) / 16.0, rng.randf_range(0.0, TAU), 0.0, rng.randf_range(0.24, 0.42)))
	for i in 12:
		var idx_b: int = 16 + i
		var kind_b: float = 0.5 if (i < 6) else 1.0
		mm.set_instance_transform(idx_b, Transform3D.IDENTITY)
		mm.set_instance_custom_data(idx_b, Color(float(i % 6) / 6.0, rng.randf_range(0.0, TAU), kind_b, rng.randf_range(0.45, 0.72)))
	var sp_mat := ShaderMaterial.new()
	sp_mat.shader = load(PORTAL_SPARKS_SHADER) as Shader
	var sp_mmi := MultiMeshInstance3D.new()
	sp_mmi.name = "PortalSparksMM"
	sp_mmi.multimesh = mm
	sp_mmi.material_override = sp_mat
	sp_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp_mmi.extra_cull_margin = 2.0
	add_child(sp_mmi)

	# 9. Existing 1 OmniLight3D (0 new lights -> total stays 24!) with subtle rhythmic pulse in _process()
	var gate_light := OmniLight3D.new()
	gate_light.light_color = Color(0.80, 0.48, 0.96, 1.0)
	gate_light.light_energy = 1.18
	gate_light.omni_range = 6.2
	gate_light.omni_attenuation = 1.22
	gate_light.shadow_enabled = false
	gate_light.position = Vector3(0.0, 1.90, 0.65)
	add_child(gate_light)
	_gate_light = gate_light


func _process(delta: float) -> void:
	_pulse_time += delta
	_update_proximity_labels(delta)

	if is_gate:
		if _gate_light != null:
			_gate_light.light_energy = 1.18 + 0.18 * sin(_pulse_time * 2.4) + 0.07 * cos(_pulse_time * 4.3)
		return

	if is_door:
		if _door_ring != null and _door_ring.visible:
			_door_ring.position.y = 1.15 + sin(_pulse_time * 3.4) * 0.08
			_door_ring.rotate_y(delta * 1.8)
		return

	if is_singing:
		if sprite != null:
			sprite.position.y = sprite_height_m * 0.5 + absf(sin(_pulse_time * 3.6)) * 0.055
			sprite.rotation_degrees.z = sin(_pulse_time * 2.5) * 3.2
		for entry in _music_notes:
			var n_lbl := entry["node"] as Label3D
			var ph: float = float(entry["phase"])
			var x_off: float = float(entry["x_off"])
			var cyc: float = fmod(_pulse_time * 0.52 + ph / TAU, 1.0)
			n_lbl.position = Vector3(
				x_off + sin(_pulse_time * 2.4 + ph) * 0.18,
				sprite_height_m + 0.10 + cyc * 0.85,
				0.12
			)
			n_lbl.modulate.a = sin(cyc * PI) * 0.95

	if is_playing_child and sprite != null:
		sprite.position.y = sprite_height_m * 0.5 + absf(sin(_pulse_time * 8.2)) * 0.16

	if wander_points.size() >= 2 and not _is_highlighted:
		if _pause_timer > 0.0:
			_pause_timer -= delta
		else:
			var target := wander_points[_wp_index]
			var diff := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
			var dist := diff.length()
			if dist < 0.18:
				_wp_index = (_wp_index + 1) % wander_points.size()
				_pause_timer = randf_range(0.25, 0.70) if is_playing_child else randf_range(2.0, 3.8)
			else:
				var dir := diff / dist
				var walk_spd: float = 2.35 if is_playing_child else 1.45
				global_position += dir * walk_spd * delta
				if not is_zero_approx(dir.x):
					sprite.flip_h = dir.x < 0.0


func _update_proximity_labels(delta: float) -> void:
	# Show ONLY ONE label at a time: the single closest highlighted target within Area3D range
	var near: bool = _is_highlighted and _player_in_range
	if _is_highlighted and not near and _proximity_area != null:
		for body in _proximity_area.get_overlapping_bodies():
			if body is Node3D and (body as Node3D).is_in_group(&"lobby_player"):
				near = true
				_player_in_range = true
				break

	var target_alpha: float = 1.0 if near else 0.0
	name_label.modulate.a = move_toward(name_label.modulate.a, target_alpha, delta * 9.0)
	name_label.visible = name_label.modulate.a > 0.02


func set_highlighted(active: bool) -> void:
	_is_highlighted = active
	prompt_label.visible = active
	if is_door and _door_ring != null:
		_door_ring.visible = active


func trigger_interact(actor: Node3D) -> void:
	if not is_gate and not is_door and actor != null:
		sprite.flip_h = actor.global_position.x < global_position.x
	interacted.emit(self)
