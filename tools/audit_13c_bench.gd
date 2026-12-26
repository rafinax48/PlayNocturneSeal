extends Node

# Tahap 13C — Standardized Per-Step Performance Benchmark & Regression Verification Harness
# Env vars:
#   NOCTURNE_NO_SAVE=1 (mandatory)
#   BENCH_STEP=step0_baseline | step1_shadows | step2_merged | step3_primitives | step4_extra
#   BENCH_FULL=1 (also run 3x Kuroha walk light audit, 12/12 ReturnAnchor, 12/12 NPC + enhance modal)
#   BENCH_CLOSEUP=1 (also capture tight close-ups of library & guild_hall exterior)

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const SCRATCH_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/"

const TOWN_STATIONS: Array[Dictionary] = [
	{"id": "spawn", "label": "Spawn (x=0, Atas)", "pos": Vector3(0.0, 0.0, -8.8), "primary": true},
	{"id": "west_upper", "label": "Barat Atas (x=-20)", "pos": Vector3(-20.0, 0.0, -8.8), "primary": true},
	{"id": "east_upper", "label": "Timur Atas (x=+20)", "pos": Vector3(20.0, 0.0, -8.8), "primary": true},
	{"id": "center_lower", "label": "Pusat Bawah (x=0)", "pos": Vector3(0.0, -1.2, 10.2), "primary": true},
	{"id": "west_lower", "label": "Barat Bawah (x=-20)", "pos": Vector3(-20.0, -1.2, 10.2), "primary": false},
	{"id": "east_lower", "label": "Timur Bawah (x=+20)", "pos": Vector3(20.0, -1.2, 10.2), "primary": false},
]

const COMPARE_SHOTS: Array[Dictionary] = [
	{"id": "spawn", "pos": Vector3(0.0, 0.0, -8.8)},
	{"id": "library_guild", "pos": Vector3(10.0, 0.0, -8.8)},
	{"id": "noble_manor", "pos": Vector3(-6.2, 0.0, -8.8)},
	{"id": "tavern_blacksmith", "pos": Vector3(-17.0, 0.0, -8.8)},
]

const BUILDINGS: Array[String] = [
	"tavern", "blacksmith", "noble_manor", "guild_hall", "library", "market_hall",
	"cottage_sw", "house_sw", "armory", "apothecary", "house_se", "cottage_se",
]

var _step_name: String = "step0_baseline"
var _run_full: bool = false
var _run_closeup: bool = false
var _shots_dir: String = ""

var _active_scene: Node = null
# Phase 0: Town 6 stations perf (clean frames, no screenshot I/O)
# Phase 1: Town comparison screenshots + optional closeups + light audit (+ optional 3x walk)
# Phase 2: 12 interiors perf (+ optional NPC checks + guild_hall/library interior shots)
# Phase 3: Optional 12/12 ReturnAnchor checks + save JSON & quit
var _phase: int = 0
var _idx: int = 0
var _frames: int = 0
var _delta_sum: float = 0.0
var _dc_sum: float = 0.0
var _prim_sum: float = 0.0
var _sample_n: int = 0
var _entrances_by_id: Dictionary = {}

var _report: Dictionary = {
	"step": "",
	"town_stations": [],
	"town_summary": {},
	"town_lights": {},
	"town_walk_audit": {},
	"interiors": {},
	"interiors_summary": {},
	"return_anchor_tests": {},
	"final_save_check": {},
}


func _ready() -> void:
	var env_step := OS.get_environment("BENCH_STEP")
	if not env_step.is_empty():
		_step_name = env_step
	_run_full = (OS.get_environment("BENCH_FULL") == "1")
	_run_closeup = (OS.get_environment("BENCH_CLOSEUP") == "1")
	_shots_dir = SCRATCH_DIR + "bench_13c_shots/" + _step_name + "/"
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	_report["step"] = _step_name
	_load_lobby()
	_move_player_to_station(0)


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


func _move_player_to_station(st_idx: int) -> void:
	if _active_scene == null or st_idx >= TOWN_STATIONS.size():
		return
	var pos: Vector3 = TOWN_STATIONS[st_idx]["pos"] as Vector3
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	if p != null:
		p.global_position = pos
		p.velocity = Vector3.ZERO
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
		0: _process_phase0_town_perf(delta)
		1: _process_phase1_town_shots()
		2: _process_phase2_interiors(delta)
		3: _process_phase3_finalize()


func _process_phase0_town_perf(delta: float) -> void:
	# 15 warmup frames + 30 clean sample frames (zero screenshot I/O)
	if _frames >= 16 and _frames <= 45:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1
	if _frames == 46:
		var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
		var st: Dictionary = TOWN_STATIONS[_idx]
		(_report["town_stations"] as Array).append({
			"id": st["id"],
			"label": st["label"],
			"primary": st["primary"],
			"avg_fps": snappedf(1.0 / maxf(0.0001, avg_dt), 0.1),
			"avg_frame_ms": snappedf(avg_dt * 1000.0, 0.2),
			"avg_draw_calls": int(round(_dc_sum / maxf(1.0, float(_sample_n)))),
			"avg_primitives": int(round(_prim_sum / maxf(1.0, float(_sample_n)))),
		})
		_reset_accum()
		_idx += 1
		_frames = 0
		if _idx < TOWN_STATIONS.size():
			_move_player_to_station(_idx)
		else:
			_compute_town_summary()
			_run_town_light_audit(_run_full)
			_phase = 1
			_idx = 0
			_frames = 0
			_position_for_compare_shot(0)


func _compute_town_summary() -> void:
	var stations: Array = _report["town_stations"]
	var p_fps: float = 0.0
	var p_ms: float = 0.0
	var p_dc: float = 0.0
	var p_pr: float = 0.0
	var p_n: int = 0
	var a_fps: float = 0.0
	var a_ms: float = 0.0
	var a_dc: float = 0.0
	var a_pr: float = 0.0
	var min_fps: float = 999.0
	for s_var in stations:
		var s := s_var as Dictionary
		var f: float = float(s["avg_fps"])
		min_fps = minf(min_fps, f)
		a_fps += f
		a_ms += float(s["avg_frame_ms"])
		a_dc += float(s["avg_draw_calls"])
		a_pr += float(s["avg_primitives"])
		if bool(s["primary"]):
			p_fps += f
			p_ms += float(s["avg_frame_ms"])
			p_dc += float(s["avg_draw_calls"])
			p_pr += float(s["avg_primitives"])
			p_n += 1
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var counts := _count_subtree_nodes([kmap])
	var all_n: float = maxf(1.0, float(stations.size()))
	var pri_n: float = maxf(1.0, float(p_n))
	_report["town_summary"] = {
		"primary4_avg_fps": snappedf(p_fps / pri_n, 0.1),
		"primary4_avg_ms": snappedf(p_ms / pri_n, 0.2),
		"primary4_avg_dc": int(round(p_dc / pri_n)),
		"primary4_avg_prims": int(round(p_pr / pri_n)),
		"all6_avg_fps": snappedf(a_fps / all_n, 0.1),
		"all6_avg_ms": snappedf(a_ms / all_n, 0.2),
		"all6_avg_dc": int(round(a_dc / all_n)),
		"all6_avg_prims": int(round(a_pr / all_n)),
		"min_station_fps": snappedf(min_fps, 0.1),
		"town_meshes": counts["meshes"],
		"town_sprites": counts["sprites"],
		"town_shadow_casters": counts["shadow_casters"],
		"town_unique_mats": counts["unique_mats"],
	}


func _position_for_compare_shot(shot_i: int) -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if shot_i < COMPARE_SHOTS.size():
		if p != null:
			p.global_position = COMPARE_SHOTS[shot_i]["pos"] as Vector3
		if cam != null:
			cam.set(&"camera_offset", Vector3(0.0, 8.8, 19.8))
			cam.set(&"look_offset", Vector3(0.0, 1.25, -1.0))
			cam.call(&"snap_to_target")
	elif _run_closeup:
		var cu_idx: int = shot_i - COMPARE_SHOTS.size()
		# Tight close-ups of guild_hall (x=6.2) and library (x=13.4) with Kuroha standing cleanly to side of door
		if cu_idx == 0:
			if p != null:
				p.global_position = Vector3(6.2, 0.0, -10.5)
			if cam != null:
				cam.set(&"camera_offset", Vector3(0.0, 4.6, 10.6))
				cam.set(&"look_offset", Vector3(0.0, 2.35, -2.0))
				cam.call(&"snap_to_target")
		elif cu_idx == 1:
			if p != null:
				p.global_position = Vector3(13.4, 0.0, -10.5)
			if cam != null:
				cam.set(&"camera_offset", Vector3(0.0, 4.8, 11.4))
				cam.set(&"look_offset", Vector3(0.0, 2.55, -2.0))
				cam.call(&"snap_to_target")


func _process_phase1_town_shots() -> void:
	var total_shots: int = COMPARE_SHOTS.size() + (2 if _run_closeup else 0)
	if _frames == 5:
		if _idx < COMPARE_SHOTS.size():
			_save_shot("shot_" + str(COMPARE_SHOTS[_idx]["id"]) + ".png")
		else:
			var cu_idx: int = _idx - COMPARE_SHOTS.size()
			var cu_name: String = "closeup_guild_hall.png" if cu_idx == 0 else "closeup_library.png"
			_save_shot(cu_name)
		_idx += 1
		_frames = 0
		if _idx < total_shots:
			_position_for_compare_shot(_idx)
		else:
			_phase = 2
			_idx = 0
			_frames = 0
			_reset_accum()
			_load_interior(BUILDINGS[0])


func _process_phase2_interiors(delta: float) -> void:
	# 15 warmup frames + 25 clean sample frames
	if _frames >= 16 and _frames <= 40:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1
	if _frames == 41:
		var bid: String = BUILDINGS[_idx]
		var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
		var room_root := _active_scene.get_node_or_null("RoomRoot")
		var counts := _count_subtree_nodes([room_root])
		var npc_ok: bool = true
		var npc_mode: String = ""
		if _run_full:
			var npc_res := _check_interior_npc()
			npc_ok = bool(npc_res["ok"])
			npc_mode = str(npc_res["mode"])
		_report["interiors"][bid] = {
			"avg_fps": snappedf(1.0 / maxf(0.0001, avg_dt), 0.1),
			"avg_frame_ms": snappedf(avg_dt * 1000.0, 0.2),
			"avg_draw_calls": int(round(_dc_sum / maxf(1.0, float(_sample_n)))),
			"avg_primitives": int(round(_prim_sum / maxf(1.0, float(_sample_n)))),
			"meshes": counts["meshes"],
			"shadow_casters": counts["shadow_casters"],
			"unique_mats": counts["unique_mats"],
			"npc_mode": npc_mode,
			"interaction_ok": npc_ok,
		}
		if bid == "guild_hall" or bid == "library":
			_save_shot("shot_int_" + bid + ".png")

		_reset_accum()
		_idx += 1
		_frames = 0
		if _idx < BUILDINGS.size():
			_load_interior(BUILDINGS[_idx])
		else:
			_compute_interiors_summary()
			_phase = 3
			_frames = 0
			if _run_full:
				_load_lobby()


func _compute_interiors_summary() -> void:
	var ints: Dictionary = _report["interiors"]
	var min_fps: float = 999.0
	var sum_fps: float = 0.0
	var max_dc: int = 0
	var max_prims: int = 0
	for bid in BUILDINGS:
		var d: Dictionary = ints[bid]
		var f: float = float(d["avg_fps"])
		min_fps = minf(min_fps, f)
		sum_fps += f
		max_dc = maxi(max_dc, int(d["avg_draw_calls"]))
		max_prims = maxi(max_prims, int(d["avg_primitives"]))
	_report["interiors_summary"] = {
		"avg_fps": snappedf(sum_fps / float(BUILDINGS.size()), 0.1),
		"min_fps": snappedf(min_fps, 0.1),
		"max_dc": max_dc,
		"max_prims": max_prims,
	}


func _check_interior_npc() -> Dictionary:
	var world := _active_scene.get_node_or_null("World")
	var npc_node: Node3D = null
	var exit_ok: bool = false
	if world != null:
		for ch in world.get_children():
			if ch.get(&"interaction_mode") == &"exit_building":
				exit_ok = true
			elif ch.has_signal(&"interacted") and not bool(ch.get(&"is_door")):
				npc_node = ch as Node3D
	if npc_node == null:
		return {"ok": false, "mode": "missing"}
	var mode: String = str(npc_node.get(&"interaction_mode"))
	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	var shop := _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	var opened: bool = false
	if mode == "dialogue" and dlg != null:
		dlg.call(&"start_dialogue", str(npc_node.get(&"dialogue_id")))
		opened = dlg.visible
		dlg.visible = false
	elif shop != null:
		shop.call(&"open_mode", StringName(mode))
		opened = shop.visible
		shop.visible = false
	return {"ok": (opened and exit_ok), "mode": mode}


func _process_phase3_finalize() -> void:
	if _run_full and _frames < 6:
		return
	if _run_full and _active_scene != null:
		var kmap := _active_scene.get_node_or_null("KingdomMap3D")
		var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
		for bid in BUILDINGS:
			var e: Dictionary = _entrances_by_id.get(bid, {}) as Dictionary
			var dp: Vector3 = e.get("door_pos", Vector3.ZERO) as Vector3
			var rp: Vector2 = e.get("return_pos", Vector2.ZERO) as Vector2
			var gy: float = float(kmap.call(&"get_ground_y_for_z", rp.y)) if kmap != null else 0.0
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
	var out_json := SCRATCH_DIR + "bench_13c_" + _step_name + ".json"
	var f := FileAccess.open(out_json, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "  "))
		f.close()

	var ts: Dictionary = _report["town_summary"]
	var isum: Dictionary = _report["interiors_summary"]
	var tl: Dictionary = _report["town_lights"]
	print("BENCH_13C_DONE step=", _step_name,
		" pri4_fps=", ts.get("primary4_avg_fps", 0),
		" all6_fps=", ts.get("all6_avg_fps", 0),
		" min_town_fps=", ts.get("min_station_fps", 0),
		" pri4_dc=", ts.get("primary4_avg_dc", 0),
		" pri4_prims=", ts.get("primary4_avg_prims", 0),
		" min_int_fps=", isum.get("min_fps", 0),
		" over8_meshes=", tl.get("meshes_exceeding_8_limit_count", -1),
		" max_mesh_lights=", tl.get("max_omnilights_on_single_mesh", -1))
	get_tree().quit(0)


func _run_town_light_audit(with_walk: bool) -> void:
	var all_lights: Array[OmniLight3D] = []
	_collect_omnilights(_active_scene, all_lights)
	var light_records: Array[Dictionary] = []
	for l in all_lights:
		if not l.is_visible_in_tree():
			continue
		light_records.append({"node": l, "range": l.omni_range})

	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var all_meshes: Array[MeshInstance3D] = []
	if kmap != null:
		_collect_meshes(kmap, all_meshes)

	var mesh_entries: Array[Dictionary] = []
	for mi in all_meshes:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
		mesh_entries.append({"path": str(kmap.get_path_to(mi)), "aabb": aabb})

	var over_8: Array[Dictionary] = []
	var max_l: int = 0
	var worst_p: String = ""
	for me in mesh_entries:
		var aabb: AABB = me["aabb"] as AABB
		var hits: int = 0
		for lr in light_records:
			var lp: Vector3 = (lr["node"] as OmniLight3D).global_position
			var clamped := Vector3(
				clampf(lp.x, aabb.position.x, aabb.end.x),
				clampf(lp.y, aabb.position.y, aabb.end.y),
				clampf(lp.z, aabb.position.z, aabb.end.z)
			)
			if clamped.distance_to(lp) <= float(lr["range"]):
				hits += 1
		if hits > max_l:
			max_l = hits
			worst_p = str(me["path"])
		if hits > 8:
			over_8.append({"path": str(me["path"]), "lights": hits})

	_report["town_lights"] = {
		"total_omnilights": light_records.size(),
		"total_meshes_checked": mesh_entries.size(),
		"max_omnilights_on_single_mesh": max_l,
		"worst_mesh_path": worst_p,
		"meshes_exceeding_8_limit_count": over_8.size(),
		"over8_details": over_8.slice(0, 10),
	}

	if not with_walk:
		return

	var player := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var orig_ppos: Vector3 = player.global_position if player != null else Vector3.ZERO
	var total_over8_steps: int = 0
	var max_walk_mesh_l: int = 0
	var worst_walk_m: String = ""
	var walk_passes: Array[Dictionary] = []

	for pass_i in range(3):
		var u_swaps: int = 0
		var l_swaps: int = 0
		var u_max: int = 0
		var l_max: int = 0
		for x_i in range(-24, 25, 2):
			if player != null:
				player.global_position = Vector3(float(x_i), 0.0, -10.5)
			var r := _eval_walk_max(light_records, mesh_entries)
			u_max = maxi(u_max, int(r["max_l"]))
			if int(r["max_l"]) > max_walk_mesh_l:
				max_walk_mesh_l = int(r["max_l"])
				worst_walk_m = str(r["worst"])
			if int(r["over8"]) > 0:
				total_over8_steps += 1
				u_swaps += 1
		for x_i in range(-24, 25, 2):
			if player != null:
				player.global_position = Vector3(float(x_i), -1.2, 9.4)
			var r := _eval_walk_max(light_records, mesh_entries)
			l_max = maxi(l_max, int(r["max_l"]))
			if int(r["max_l"]) > max_walk_mesh_l:
				max_walk_mesh_l = int(r["max_l"])
				worst_walk_m = str(r["worst"])
			if int(r["over8"]) > 0:
				total_over8_steps += 1
				l_swaps += 1
		walk_passes.append({"pass": pass_i + 1, "upper_max_mesh": u_max, "upper_over8": u_swaps, "lower_max_mesh": l_max, "lower_over8": l_swaps})

	if player != null:
		player.global_position = orig_ppos
	_report["town_walk_audit"] = {
		"passes": walk_passes,
		"max_mesh_lights_during_3x_walk": max_walk_mesh_l,
		"worst_walk_mesh": worst_walk_m,
		"total_over8_mesh_steps": total_over8_steps,
	}


func _eval_walk_max(light_records: Array[Dictionary], mesh_entries: Array[Dictionary]) -> Dictionary:
	var lpos: Array[Vector3] = []
	var lrng: Array[float] = []
	for lr in light_records:
		lpos.append((lr["node"] as OmniLight3D).global_position)
		lrng.append(float(lr["range"]))
	var max_l: int = 0
	var over8: int = 0
	var worst: String = ""
	for me in mesh_entries:
		var aabb: AABB = me["aabb"] as AABB
		var hits: int = 0
		for i in range(lpos.size()):
			var lp: Vector3 = lpos[i]
			var cl := Vector3(clampf(lp.x, aabb.position.x, aabb.end.x), clampf(lp.y, aabb.position.y, aabb.end.y), clampf(lp.z, aabb.position.z, aabb.end.z))
			if cl.distance_to(lp) <= lrng[i]:
				hits += 1
		if hits > max_l:
			max_l = hits
			worst = str(me["path"])
		if hits > 8:
			over8 += 1
	return {"max_l": max_l, "over8": over8, "worst": worst}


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
				var m := mi.material_override
				if m == null and mi.mesh.get_surface_count() > 0:
					m = mi.mesh.surface_get_material(0)
				if m != null:
					mats[m.get_instance_id()] = true
		elif cur is Sprite3D or cur is AnimatedSprite3D:
			var sp := cur as SpriteBase3D
			sprites += 1
			if sp.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow_casters += 1
		for ch in cur.get_children():
			stack.append(ch)
	return {"meshes": meshes, "sprites": sprites, "shadow_casters": shadow_casters, "unique_mats": mats.size()}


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


func _reset_accum() -> void:
	_delta_sum = 0.0
	_dc_sum = 0.0
	_prim_sum = 0.0
	_sample_n = 0


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(_shots_dir + filename)
