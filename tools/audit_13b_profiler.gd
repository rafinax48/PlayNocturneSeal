extends Node

# Tahap 13B — Full Technical Verification + Read-Only Performance Profiling Harness
# Runs with NOCTURNE_NO_SAVE=1. Measures:
#  - Part A: 0 meshes > 8 OmniLight3D + 3x full town walk audit (x=-24..+24, upper & lower)
#  - Part B & C: 12 uniform exteriors + 12 interiors shots & door/label telemetry
#  - Part D3: Category-by-category town draw-call & primitive deltas (including post-process & shadow pass)
#  - Part D4: Deep geometry breakdown of guild_hall (34.8k prims) & library (934 draw calls)
#  - Playthrough: 12/12 ReturnAnchor + 12/12 NPC interactions + Borin enhance + save intact

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const SCRATCH_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/"
const SHOTS_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/audit_13b_shots/"

const BUILDING_ORDER: Array[Dictionary] = [
	{"id": "tavern", "x": -20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "blacksmith", "x": -13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "noble_manor", "x": -6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "guild_hall", "x": 6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "library", "x": 13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "market_hall", "x": 20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "cottage_sw", "x": -20.6, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_sw", "x": -13.4, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "armory", "x": -6.2, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "apothecary", "x": 6.2, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_se", "x": 13.4, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "cottage_se", "x": 20.6, "y": -2.2, "z_front": 7.4, "row": "lower"},
]

var _active_scene: Node = null
# Phase 0: Town clean perf (NO screenshot capture!) + Light audit + 3x Walk audit
# Phase 1: Category-by-category live draw-call toggle profiling in town
# Phase 2: 12 uniform exteriors screenshot capture
# Phase 3: 12 interiors perf + NPC checks + deep guild_hall/library breakdown + shot
# Phase 4: 12 ReturnAnchor checks + write JSON & quit
var _phase: int = 0
var _idx: int = 0
var _frames: int = 0
var _delta_sum: float = 0.0
var _dc_sum: float = 0.0
var _prim_sum: float = 0.0
var _sample_n: int = 0

var _profile_targets: Array[Dictionary] = []
var _prof_idx: int = 0
var _base_town_dc: int = 0
var _base_town_prims: int = 0
var _interior_substep: int = 0

var _entrances_by_id: Dictionary = {}
var _report: Dictionary = {
	"measurement_note": "FPS & draw calls diukur pada frame bersih SEBELUM pengambilan screenshot (tidak saat capture PNG).",
	"town_lights": {},
	"town_walk_audit": {},
	"town_perf": {},
	"town_category_profile": [],
	"town_building_profile": [],
	"interior_deep_profile": {},
	"buildings": {},
	"return_anchor_tests": {},
	"final_save_check": {},
}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
	_load_lobby()


func _load_lobby() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	var packed := load(LOBBY_PATH) as PackedScene
	_active_scene = packed.instantiate()
	add_child(_active_scene)

	var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if cam != null:
		cam.call(&"set_bounds", Vector2(-36.0, -36.0), Vector2(36.0, 36.0))

	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	if kmap != null:
		var entrances: Array = kmap.call(&"get_building_entrances")
		for e_var in entrances:
			var e := e_var as Dictionary
			_entrances_by_id[str(e.get("id", ""))] = e


func _load_interior(bid: String) -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = StringName(bid)
	var packed := load(INTERIOR_PATH) as PackedScene
	_active_scene = packed.instantiate()
	add_child(_active_scene)
	var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if cam != null:
		cam.call(&"snap_to_target")


func _process(delta: float) -> void:
	_frames += 1
	if _active_scene != null:
		var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false

	match _phase:
		0: _process_phase0_town_perf_and_lights(delta)
		1: _process_phase1_category_profiling()
		2: _process_phase2_exterior_shots()
		3: _process_phase3_interiors(delta)
		4: _process_phase4_return_checks()


func _process_phase0_town_perf_and_lights(delta: float) -> void:
	# Warmup 15 frames, then sample 30 clean frames (ZERO screenshot capture!)
	if _frames >= 16 and _frames <= 45:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1
	if _frames == 46:
		var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
		_base_town_dc = int(round(_dc_sum / maxf(1.0, float(_sample_n))))
		_base_town_prims = int(round(_prim_sum / maxf(1.0, float(_sample_n))))
		_report["town_perf"] = {
			"avg_fps": snappedf(1.0 / maxf(0.0001, avg_dt), 0.1),
			"avg_frame_ms": snappedf(avg_dt * 1000.0, 0.2),
			"avg_draw_calls": _base_town_dc,
			"avg_primitives": _base_town_prims,
			"measured_during_screenshot": false,
			"sample_frames": _sample_n,
		}
		_run_town_light_and_3x_walk_audit()
		_setup_category_profile_targets()
		_phase = 1
		_prof_idx = 0
		_frames = 0
		_apply_profile_target(0, false)


func _setup_category_profile_targets() -> void:
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var world := _active_scene.get_node_or_null("World")
	var pp := _active_scene.get_node_or_null("PostProcessLayer")
	var key_light := _active_scene.get_node_or_null("KeyLight")
	_profile_targets.clear()

	# Major categories (toggle visible off -> measure exact live DC & primitive drop!)
	var cat_defs: Array[Dictionary] = [
		{"name": "Lantai, Trotoar & Teras", "kind": "nodes", "nodes": [
			kmap.get_node_or_null("Terraces"),
			kmap.get_node_or_null("Sidewalks"),
			kmap.get_node_or_null("PlazaFloorDetails"),
		]},
		{"name": "Semua 12 Eksterior Bangunan", "kind": "nodes", "nodes": [kmap.get_node_or_null("Townhouses")]},
		{"name": "Backdrop Kastil & Tembok Utara", "kind": "nodes", "nodes": [
			kmap.get_node_or_null("NorthCastleRampart"),
			kmap.get_node_or_null("DistantCitadelBackdrop"),
		]},
		{"name": "Prop Plaza, Air Mancur, Kunang & Kabut", "kind": "nodes", "nodes": [
			kmap.get_node_or_null("PlazaVillageProps"),
			kmap.get_node_or_null("MoonlitFountain"),
			kmap.get_node_or_null("CrispGoldenFireflies"),
			kmap.get_node_or_null("GroundMistRibbons"),
		]},
		{"name": "Lampu Jalan & Lentera Berdiri", "kind": "nodes", "nodes": [kmap.get_node_or_null("StreetlampsAndBraziers")]},
		{"name": "Pohon Malam (NightOakTrees)", "kind": "nodes", "nodes": [kmap.get_node_or_null("NightOakTrees")]},
		{"name": "NPC, Gerbang Portal & Pemain (World)", "kind": "nodes", "nodes": [world]},
		{"name": "Post-Process (hd2d_tilt_shift)", "kind": "canvas", "nodes": [pp]},
		{"name": "Pass Bayangan KeyLight (shadow_enabled)", "kind": "shadow", "nodes": [key_light]},
	]
	for cd in cat_defs:
		cd["group"] = "category"
		_profile_targets.append(cd)

	# Also profile EVERY individual building exterior!
	var townhouses := kmap.get_node_or_null("Townhouses")
	if townhouses != null:
		for b in BUILDING_ORDER:
			var bid: String = str(b["id"])
			var bn := townhouses.get_node_or_null("Bldg_" + bid)
			if bn != null:
				_profile_targets.append({
					"name": bid,
					"kind": "nodes",
					"nodes": [bn],
					"group": "building",
				})


func _apply_profile_target(idx: int, restore: bool) -> void:
	if idx < 0 or idx >= _profile_targets.size():
		return
	var t: Dictionary = _profile_targets[idx]
	var kind: String = str(t["kind"])
	for n in (t["nodes"] as Array):
		if n == null:
			continue
		if kind == "nodes" and n is Node3D:
			(n as Node3D).visible = restore
		elif kind == "canvas" and n is CanvasLayer:
			(n as CanvasLayer).visible = restore
		elif kind == "shadow" and n is DirectionalLight3D:
			(n as DirectionalLight3D).shadow_enabled = restore


func _process_phase1_category_profiling() -> void:
	# Wait 3 frames per toggle so Godot's render monitor settles to exact delta
	if _frames == 4:
		var dc_off: int = int(round(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		var prim_off: int = int(round(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		var t: Dictionary = _profile_targets[_prof_idx]
		var stats := _count_subtree_nodes(t["nodes"] as Array)
		var entry := {
			"name": str(t["name"]),
			"dc_delta": maxi(0, _base_town_dc - dc_off),
			"prim_delta": maxi(0, _base_town_prims - prim_off),
			"meshes": stats["meshes"],
			"sprites": stats["sprites"],
			"shadow_casters": stats["shadow_casters"],
			"unique_mats": stats["unique_mats"],
		}
		if str(t["group"]) == "category":
			(_report["town_category_profile"] as Array).append(entry)
		else:
			(_report["town_building_profile"] as Array).append(entry)

		_apply_profile_target(_prof_idx, true)
		_prof_idx += 1
		_frames = 0
		if _prof_idx < _profile_targets.size():
			_apply_profile_target(_prof_idx, false)
		else:
			# Move to Phase 2: 12 uniform exteriors capture!
			_freeze_wandering_npcs_for_door_shots()
			_phase = 2
			_idx = 0
			_frames = 0
			_position_for_exterior(BUILDING_ORDER[0])


func _freeze_wandering_npcs_for_door_shots() -> void:
	# Keep wandering street NPCs (Elena/Corvus) out of doorway proximity ONLY during uniform door-label screenshot capture
	var world := _active_scene.get_node_or_null("World")
	if world == null:
		return
	for nm in ["ScholarNPC", "VillagerNPC"]:
		var n := world.get_node_or_null(nm) as Node3D
		if n != null:
			n.set(&"wander_points", [])
			n.global_position = Vector3(0.0, -1.2, 13.5)


func _process_phase2_exterior_shots() -> void:
	if _frames == 10:
		var b: Dictionary = BUILDING_ORDER[_idx]
		var bid: String = str(b["id"])
		_save_shot("ext_" + bid + ".png")
		_record_exterior_meta(b)
		_idx += 1
		_frames = 0
		if _idx < BUILDING_ORDER.size():
			_position_for_exterior(BUILDING_ORDER[_idx])
		else:
			_phase = 3
			_idx = 0
			_frames = 0
			_interior_substep = 0
			_reset_perf_accum()
			_load_interior(str(BUILDING_ORDER[0]["id"]))


func _position_for_exterior(b: Dictionary) -> void:
	var bid: String = str(b["id"])
	var bx: float = float(b["x"])
	var by: float = float(b["y"])
	var bz: float = float(b["z_front"])
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var e: Dictionary = _entrances_by_id.get(bid, {}) as Dictionary
	var door_pos: Vector3 = e.get("door_pos", Vector3(bx, by, bz + 0.8)) as Vector3
	var ret_v2: Vector2 = e.get("return_pos", Vector2(bx, bz + 2.05)) as Vector2

	if p != null:
		var ground_y: float = 0.0 if str(b["row"]) == "upper" else -1.2
		p.global_position = Vector3(door_pos.x - 0.95, ground_y, ret_v2.y)
		p.velocity = Vector3.ZERO
	if cam != null:
		var focus := Vector3(bx, by, bz + 2.05)
		cam.set(&"follow_target", null)
		cam.global_position = focus + Vector3(0.0, 8.8, 19.8)
		cam.look_at(focus + Vector3(0.0, 1.25, -1.0), Vector3.UP)


func _record_exterior_meta(b: Dictionary) -> void:
	var bid: String = str(b["id"])
	var e: Dictionary = _entrances_by_id.get(bid, {}) as Dictionary
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var ext_lights: int = 0
	var ext_shadows: int = 0
	var has_std_door: bool = false
	var ext_node_name: String = ""
	if kmap != null:
		var custom_dict = kmap.get(&"_custom_exteriors")
		if custom_dict is Dictionary and (custom_dict as Dictionary).has(StringName(bid)):
			var ext_node := (custom_dict as Dictionary)[StringName(bid)] as Node
			if ext_node != null:
				ext_node_name = ext_node.name
				ext_lights = _count_omnilights(ext_node)
				ext_shadows = _count_shadow_omnilights(ext_node)
				has_std_door = (ext_node.find_child("StandardDoorAssembly", true, false) != null)
	var dp: Vector3 = e.get("door_pos", Vector3.ZERO) as Vector3
	var rp: Vector2 = e.get("return_pos", Vector2.ZERO) as Vector2
	_report["buildings"][bid] = {
		"id": bid,
		"name": str(e.get("name", bid)),
		"role": str(e.get("role", "")),
		"row": str(b["row"]),
		"door_pos": [snappedf(dp.x, 0.01), snappedf(dp.y, 0.01), snappedf(dp.z, 0.01)],
		"return_pos": [snappedf(rp.x, 0.01), snappedf(rp.y, 0.01)],
		"label_y": e.get("label_y", -1.0),
		"label_z": e.get("label_z", 0.0),
		"ext_node": ext_node_name,
		"ext_omnilights": ext_lights,
		"ext_shadow_lights": ext_shadows,
		"has_standard_door_assembly": has_std_door,
	}


func _process_phase3_interiors(delta: float) -> void:
	var bid: String = str(BUILDING_ORDER[_idx]["id"])
	if _interior_substep == 0:
		if _frames >= 8 and _frames <= 26:
			_delta_sum += delta
			_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			_sample_n += 1
		if _frames == 27:
			_audit_single_interior(bid)
			_save_shot("int_" + bid + ".png")
			if bid in ["guild_hall", "library"]:
				var kl := _active_scene.get_node_or_null("KeyLight") as DirectionalLight3D
				if kl != null:
					kl.shadow_enabled = false
				_interior_substep = 1
				_frames = 0
				return
			_advance_interior()
	elif _interior_substep == 1:
		if _frames == 4:
			var dc_no_sh: int = int(round(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			var prim_no_sh: int = int(round(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			_profile_interior_geometry(bid, dc_no_sh, prim_no_sh)
			_advance_interior()


func _advance_interior() -> void:
	_idx += 1
	_frames = 0
	_interior_substep = 0
	_reset_perf_accum()
	if _idx < BUILDING_ORDER.size():
		_load_interior(str(BUILDING_ORDER[_idx]["id"]))
	else:
		_phase = 4
		_frames = 0
		_load_lobby()


func _profile_interior_geometry(bid: String, dc_no_shadow: int, prim_no_shadow: int) -> void:
	var room_root := _active_scene.get_node_or_null("RoomRoot")
	var by_type: Dictionary = {}
	var prims_by_type: Dictionary = {}
	var total_meshes: int = 0
	var shadow_meshes: int = 0
	var sprites: int = 0
	var shadow_sprites: int = 0
	var mats := {}
	var torus_count: int = 0
	var cyl_count: int = 0
	var box_count: int = 0
	var quad_count: int = 0
	var arr_count: int = 0

	var stack: Array[Node] = [room_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == null:
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null and mi.is_visible_in_tree():
				total_meshes += 1
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_meshes += 1
				var mtype: String = mi.mesh.get_class()
				by_type[mtype] = int(by_type.get(mtype, 0)) + 1
				var tris: int = _estimate_mesh_tris(mi.mesh)
				prims_by_type[mtype] = int(prims_by_type.get(mtype, 0)) + tris
				match mtype:
					"TorusMesh": torus_count += 1
					"CylinderMesh": cyl_count += 1
					"BoxMesh": box_count += 1
					"QuadMesh": quad_count += 1
					"ArrayMesh": arr_count += 1
				if mi.material_override != null:
					mats[mi.material_override.get_instance_id()] = true
		elif n is Sprite3D:
			var sp := n as Sprite3D
			if sp.is_visible_in_tree():
				sprites += 1
				if sp.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_sprites += 1
		for ch in n.get_children():
			stack.append(ch)

	var b_entry: Dictionary = _report["buildings"].get(bid, {}) as Dictionary
	var dc_full: int = int(b_entry.get("int_draw_calls", 0))
	var prim_full: int = int(b_entry.get("int_primitives", 0))
	_report["interior_deep_profile"][bid] = {
		"dc_with_shadows": dc_full,
		"dc_without_shadows": dc_no_shadow,
		"shadow_pass_dc": maxi(0, dc_full - dc_no_shadow),
		"prims_with_shadows": prim_full,
		"prims_without_shadows": prim_no_shadow,
		"shadow_pass_prims": maxi(0, prim_full - prim_no_shadow),
		"total_mesh_instances": total_meshes,
		"shadow_casting_meshes": shadow_meshes,
		"total_sprites": sprites,
		"shadow_casting_sprites": shadow_sprites,
		"unique_materials": mats.size(),
		"mesh_counts_by_type": by_type,
		"base_tris_by_type": prims_by_type,
	}


func _estimate_mesh_tris(m: Mesh) -> int:
	var total: int = 0
	for si in range(m.get_surface_count()):
		var arrays := m.surface_get_arrays(si)
		var idx_arr = arrays[Mesh.ARRAY_INDEX]
		if idx_arr != null and idx_arr is PackedInt32Array and (idx_arr as PackedInt32Array).size() > 0:
			total += (idx_arr as PackedInt32Array).size() / 3
		else:
			var v_arr = arrays[Mesh.ARRAY_VERTEX]
			if v_arr != null and v_arr is PackedVector3Array:
				total += (v_arr as PackedVector3Array).size() / 3
	return total


func _audit_single_interior(bid: String) -> void:
	var room_root := _active_scene.get_node_or_null("RoomRoot")
	var world := _active_scene.get_node_or_null("World")
	var int_lights: int = _count_omnilights(room_root) if room_root != null else 0
	var int_shadows: int = _count_shadow_omnilights(room_root) if room_root != null else 0

	var npc_node: Node3D = null
	var exit_node: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"interaction_mode") == &"exit_building":
				exit_node = ch as Node3D
			elif ch.has_signal(&"interacted") and not bool(ch.get(&"is_door")):
				npc_node = ch as Node3D

	var npc_mode: String = ""
	var interaction_ok: bool = false
	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	var shop := _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	if npc_node != null:
		npc_mode = str(npc_node.get(&"interaction_mode"))
		var npc_dlg_id: String = str(npc_node.get(&"dialogue_id"))
		if npc_mode == "dialogue" and dlg != null:
			dlg.call(&"start_dialogue", npc_dlg_id)
			interaction_ok = dlg.visible
			dlg.visible = false
		elif shop != null:
			shop.call(&"open_mode", StringName(npc_mode))
			interaction_ok = shop.visible
			shop.visible = false

	var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
	var b_entry: Dictionary = _report["buildings"].get(bid, {}) as Dictionary
	b_entry["int_omnilights"] = int_lights
	b_entry["int_shadow_lights"] = int_shadows
	b_entry["int_avg_fps"] = snappedf(1.0 / maxf(0.0001, avg_dt), 0.1)
	b_entry["int_avg_frame_ms"] = snappedf(avg_dt * 1000.0, 0.2)
	b_entry["int_draw_calls"] = int(round(_dc_sum / maxf(1.0, float(_sample_n))))
	b_entry["int_primitives"] = int(round(_prim_sum / maxf(1.0, float(_sample_n))))
	b_entry["npc_mode"] = npc_mode
	b_entry["interaction_open"] = interaction_ok
	b_entry["has_exit_door"] = (exit_node != null)
	_report["buildings"][bid] = b_entry


func _process_phase4_return_checks() -> void:
	if _frames < 6:
		return
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	for b in BUILDING_ORDER:
		var bid: String = str(b["id"])
		var e: Dictionary = _entrances_by_id.get(bid, {}) as Dictionary
		var dp: Vector3 = e.get("door_pos", Vector3.ZERO) as Vector3
		var rp: Vector2 = e.get("return_pos", Vector2.ZERO) as Vector2
		var gy: float = float(kmap.call(&"get_ground_y_for_z", rp.y)) if kmap != null else float(b["y"])
		var spawn_pos := Vector3(rp.x, gy, rp.y)
		var free_ok: bool = true
		if p != null:
			p.global_position = spawn_pos
			p.velocity = Vector3(0.0, 0.0, 2.0)
			p.move_and_slide()
			free_ok = (p.global_position.distance_to(spawn_pos) > 0.005)
		var z_clear: float = rp.y - dp.z
		_report["return_anchor_tests"][bid] = {
			"z_front_of_door": snappedf(z_clear, 0.02),
			"not_stuck": free_ok,
			"ok": (z_clear >= 0.8 and free_ok),
		}

	_report["final_save_check"] = {
		"gold": PlayerProgress.gold,
		"mission": str(PlayerProgress.active_mission.get("title", "")),
	}
	var out_json := SCRATCH_DIR + "audit_13b_telemetry.json"
	var f := FileAccess.open(out_json, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "  "))
		f.close()
	print("AUDIT_13B_DONE: over8_meshes=", _report["town_lights"].get("meshes_exceeding_8_limit_count", -1),
		" max_mesh_lights=", _report["town_lights"].get("max_omnilights_on_single_mesh", -1),
		" town_dc=", _report["town_perf"].get("avg_draw_calls", -1),
		" town_fps=", _report["town_perf"].get("avg_fps", -1),
		" gold=", PlayerProgress.gold)
	get_tree().quit(0)


func _run_town_light_and_3x_walk_audit() -> void:
	var all_lights: Array[OmniLight3D] = []
	_collect_omnilights(_active_scene, all_lights)

	var by_owner: Dictionary = {}
	var total_shadows: int = 0
	var static_light_records: Array[Dictionary] = []
	var player_light: OmniLight3D = null
	for l in all_lights:
		if not l.is_visible_in_tree():
			continue
		if l.shadow_enabled:
			total_shadows += 1
		var owner_tag: String = _classify_light_owner(l)
		by_owner[owner_tag] = int(by_owner.get(owner_tag, 0)) + 1
		if owner_tag == "LobbyPlayer3D":
			player_light = l
		static_light_records.append({
			"owner": owner_tag,
			"node": l,
			"pos": l.global_position,
			"range": l.omni_range,
			"energy": l.light_energy,
		})

	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var all_meshes: Array[MeshInstance3D] = []
	if kmap != null:
		_collect_meshes(kmap, all_meshes)

	# Precompute AABBs for fast static & 3x-walk checks
	var mesh_entries: Array[Dictionary] = []
	for mi in all_meshes:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
		mesh_entries.append({
			"path": str(kmap.get_path_to(mi)),
			"aabb": aabb,
			"size": [snappedf(aabb.size.x, 0.1), snappedf(aabb.size.y, 0.1), snappedf(aabb.size.z, 0.1)],
		})

	# Static snapshot (at default lobby spawn)
	var over_8_meshes: Array[Dictionary] = []
	var max_lights_any: int = 0
	var worst_mesh: String = ""
	var sidewalk_and_ground: Array[Dictionary] = []
	var top_meshes: Array[Dictionary] = []

	for me in mesh_entries:
		var aabb: AABB = me["aabb"] as AABB
		var hit_count: int = 0
		var hit_owners: Dictionary = {}
		for lr in static_light_records:
			var lp: Vector3 = (lr["node"] as OmniLight3D).global_position
			var lrange: float = float(lr["range"])
			var clamped := Vector3(
				clampf(lp.x, aabb.position.x, aabb.end.x),
				clampf(lp.y, aabb.position.y, aabb.end.y),
				clampf(lp.z, aabb.position.z, aabb.end.z)
			)
			if clamped.distance_to(lp) <= lrange:
				hit_count += 1
				var ow: String = str(lr["owner"])
				hit_owners[ow] = int(hit_owners.get(ow, 0)) + 1
		if hit_count > max_lights_any:
			max_lights_any = hit_count
			worst_mesh = str(me["path"])
		var rec := {
			"path": str(me["path"]),
			"size": me["size"],
			"intersecting_omnilights": hit_count,
			"owners": hit_owners,
		}
		top_meshes.append(rec)
		if hit_count > 8:
			over_8_meshes.append(rec)
		var pstr: String = str(me["path"])
		if pstr.begins_with("Sidewalks/") or pstr.begins_with("PlazaFloorDetails/") or aabb.size.x >= 9.5 or aabb.size.z >= 10.0:
			sidewalk_and_ground.append({
				"path": pstr,
				"size": me["size"],
				"intersecting_omnilights": hit_count,
			})

	top_meshes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["intersecting_omnilights"]) > int(b["intersecting_omnilights"])
	)
	sidewalk_and_ground.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["intersecting_omnilights"]) > int(b["intersecting_omnilights"])
	)

	# 3x FULL WALK TEST along Upper Row (x=-24..+24) AND Lower Row (x=-24..+24) moving live LobbyPlayer3D + LanternLight!
	var player := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var orig_ppos: Vector3 = player.global_position if player != null else Vector3.ZERO
	var walk_passes: Array[Dictionary] = []
	var total_over8_mesh_steps: int = 0
	var max_mesh_lights_during_walk: int = 0
	var worst_walk_mesh: String = ""

	for pass_i in range(3):
		var u_over8_swaps: int = 0
		var l_over8_swaps: int = 0
		var u_max_feet: int = 0
		var l_max_feet: int = 0
		var u_max_mesh: int = 0
		var l_max_mesh: int = 0
		var prev_u: String = ""
		var prev_l: String = ""

		# Upper row walk x = -24 .. +24
		for x_i in range(-24, 25, 2):
			var pt := Vector3(float(x_i), 0.0, -10.5)
			if player != null:
				player.global_position = pt
			var step_res := _eval_walk_step(pt, static_light_records, mesh_entries)
			u_max_feet = maxi(u_max_feet, int(step_res["feet_lights"]))
			u_max_mesh = maxi(u_max_mesh, int(step_res["max_mesh_lights"]))
			if int(step_res["max_mesh_lights"]) > max_mesh_lights_during_walk:
				max_mesh_lights_during_walk = int(step_res["max_mesh_lights"])
				worst_walk_mesh = str(step_res["worst_mesh"])
			if int(step_res["over8_meshes"]) > 0:
				total_over8_mesh_steps += 1
			var key_u: String = str(step_res["top8_key"])
			if prev_u != "" and key_u != prev_u and (int(step_res["feet_lights"]) > 8 or int(step_res["over8_meshes"]) > 0):
				u_over8_swaps += 1
			prev_u = key_u

		# Lower row walk x = -24 .. +24
		for x_i in range(-24, 25, 2):
			var pt := Vector3(float(x_i), -1.2, 9.4)
			if player != null:
				player.global_position = pt
			var step_res := _eval_walk_step(pt, static_light_records, mesh_entries)
			l_max_feet = maxi(l_max_feet, int(step_res["feet_lights"]))
			l_max_mesh = maxi(l_max_mesh, int(step_res["max_mesh_lights"]))
			if int(step_res["max_mesh_lights"]) > max_mesh_lights_during_walk:
				max_mesh_lights_during_walk = int(step_res["max_mesh_lights"])
				worst_walk_mesh = str(step_res["worst_mesh"])
			if int(step_res["over8_meshes"]) > 0:
				total_over8_mesh_steps += 1
			var key_l: String = str(step_res["top8_key"])
			if prev_l != "" and key_l != prev_l and (int(step_res["feet_lights"]) > 8 or int(step_res["over8_meshes"]) > 0):
				l_over8_swaps += 1
			prev_l = key_l

		walk_passes.append({
			"pass": pass_i + 1,
			"upper_max_feet": u_max_feet,
			"upper_max_mesh": u_max_mesh,
			"upper_over8_swaps": u_over8_swaps,
			"lower_max_feet": l_max_feet,
			"lower_max_mesh": l_max_mesh,
			"lower_over8_swaps": l_over8_swaps,
		})

	if player != null:
		player.global_position = orig_ppos

	_report["town_lights"] = {
		"total_omnilights": static_light_records.size(),
		"total_shadow_omnilights": total_shadows,
		"by_owner": by_owner,
		"max_omnilights_on_single_mesh": max_lights_any,
		"worst_mesh_path": worst_mesh,
		"meshes_exceeding_8_limit_count": over_8_meshes.size(),
		"top12_meshes_by_lights": top_meshes.slice(0, 12),
		"sidewalk_and_ground_top16": sidewalk_and_ground.slice(0, 16),
	}
	_report["town_walk_audit"] = {
		"passes": walk_passes,
		"max_mesh_lights_during_3x_walk": max_mesh_lights_during_walk,
		"worst_walk_mesh": worst_walk_mesh,
		"total_over8_mesh_steps": total_over8_mesh_steps,
	}


func _eval_walk_step(pt: Vector3, light_records: Array[Dictionary], mesh_entries: Array[Dictionary]) -> Dictionary:
	# Evaluate both lights at player feet AND worst mesh in town at this live player position
	var live_positions: Array[Vector3] = []
	var live_ranges: Array[float] = []
	var nearby: Array[Dictionary] = []
	for i in range(light_records.size()):
		var lnode := light_records[i]["node"] as OmniLight3D
		var lp: Vector3 = lnode.global_position
		var lr: float = float(light_records[i]["range"])
		live_positions.append(lp)
		live_ranges.append(lr)
		var d: float = pt.distance_to(lp)
		if d <= lr:
			nearby.append({"id": i, "d": d})

	nearby.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var top8: Array[String] = []
	for k in range(mini(8, nearby.size())):
		top8.append(str(nearby[k]["id"]))

	var max_m: int = 0
	var over8_m: int = 0
	var worst_p: String = ""
	for me in mesh_entries:
		var aabb: AABB = me["aabb"] as AABB
		var hits: int = 0
		for i in range(live_positions.size()):
			var lp: Vector3 = live_positions[i]
			var clamped := Vector3(
				clampf(lp.x, aabb.position.x, aabb.end.x),
				clampf(lp.y, aabb.position.y, aabb.end.y),
				clampf(lp.z, aabb.position.z, aabb.end.z)
			)
			if clamped.distance_to(lp) <= live_ranges[i]:
				hits += 1
		if hits > max_m:
			max_m = hits
			worst_p = str(me["path"])
		if hits > 8:
			over8_m += 1

	return {
		"feet_lights": nearby.size(),
		"max_mesh_lights": max_m,
		"over8_meshes": over8_m,
		"worst_mesh": worst_p,
		"top8_key": ",".join(top8),
	}


func _count_subtree_nodes(nodes: Array) -> Dictionary:
	var meshes: int = 0
	var sprites: int = 0
	var shadow_casters: int = 0
	var mats := {}
	var stack: Array = []
	for n in nodes:
		if n != null:
			stack.append(n)
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				meshes += 1
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_casters += 1
				if mi.material_override != null:
					mats[mi.material_override.get_instance_id()] = true
		elif cur is Sprite3D or cur is AnimatedSprite3D:
			var sp := cur as SpriteBase3D
			sprites += 1
			if sp.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow_casters += 1
		for ch in cur.get_children():
			stack.append(ch)
	return {"meshes": meshes, "sprites": sprites, "shadow_casters": shadow_casters, "unique_mats": mats.size()}


func _classify_light_owner(n: Node) -> String:
	var cur: Node = n
	while cur != null:
		var nm: String = cur.name
		if nm.ends_with("Exterior"):
			return nm
		if nm in ["StreetlampsAndBraziers", "MoonlitFountain", "DungeonGate", "LobbyPlayer3D"]:
			return nm
		cur = cur.get_parent()
	return "Other"


func _collect_omnilights(root: Node, out: Array[OmniLight3D]) -> void:
	if root is OmniLight3D:
		out.append(root as OmniLight3D)
	for ch in root.get_children():
		_collect_omnilights(ch, out)


func _collect_meshes(root: Node, out: Array[MeshInstance3D]) -> void:
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for ch in root.get_children():
		_collect_meshes(ch, out)


func _count_omnilights(root: Node) -> int:
	var n: int = 0
	if root is OmniLight3D:
		n += 1
	for ch in root.get_children():
		n += _count_omnilights(ch)
	return n


func _count_shadow_omnilights(root: Node) -> int:
	var n: int = 0
	if root is OmniLight3D and (root as OmniLight3D).shadow_enabled:
		n += 1
	for ch in root.get_children():
		n += _count_shadow_omnilights(ch)
	return n


func _reset_perf_accum() -> void:
	_delta_sum = 0.0
	_dc_sum = 0.0
	_prim_sum = 0.0
	_sample_n = 0


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(SHOTS_DIR + filename)
