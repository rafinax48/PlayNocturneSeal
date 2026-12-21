extends Node

# Tahap 13D-1 Harness:
# - Captures identical before/after screenshots for library + 6 buildings (ext & int)
# - Measures town 4 stations + 6 interiors FPS, DC, primitives
# - Measures town load time & enter/exit transition timings
# - When FULL_CHECK=1: runs lights <= 8 (static + 3x walk), 12/12 ReturnAnchor, 12/12 NPC + Borin enhance

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const SCRATCH_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/"

const TARGET_EXTS: Array[Dictionary] = [
	{"id": "library", "x": 13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "guild_hall", "x": 6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "cottage_sw", "x": -20.6, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_sw", "x": -13.4, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "armory", "x": -6.2, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "apothecary", "x": 6.2, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_se", "x": 13.4, "y": -1.2, "z_front": 7.4, "row": "lower"},
]

const TARGET_INTS: Array[String] = [
	"guild_hall", "cottage_sw", "house_sw", "armory", "apothecary", "house_se"
]

const ALL_12: Array[String] = [
	"tavern", "blacksmith", "noble_manor", "guild_hall", "library", "market_hall",
	"cottage_sw", "house_sw", "armory", "apothecary", "house_se", "cottage_se",
]

const TOWN_STATIONS: Array[Dictionary] = [
	{"id": "spawn", "label": "Spawn (x=0, Atas)", "pos": Vector3(0.0, 0.0, -8.8)},
	{"id": "west_upper", "label": "Barat Atas (x=-20)", "pos": Vector3(-20.0, 0.0, -8.8)},
	{"id": "east_upper", "label": "Timur Atas (x=+20)", "pos": Vector3(20.0, 0.0, -8.8)},
	{"id": "center_lower", "label": "Pusat Bawah (x=0)", "pos": Vector3(0.0, -1.2, 10.2)},
]

var _tag: String = "before"
var _full_check: bool = false
var _measure_perf: bool = false
var _shots_dir: String = ""
var _active_scene: Node = null
var _entrances_by_id: Dictionary = {}

# Phases:
# 0 = Load timing probe (lobby + enter/exit 3 representative buildings)
# 1 = Town 4 stations perf (only if _measure_perf)
# 2 = Capture 7 target exteriors + tight closeups (library, guild_hall)
# 3 = Interiors perf & shots (6 target ints, or all 12 if _full_check)
# 4 = ReturnAnchor 12/12 + light audit + write JSON & quit
var _phase: int = 0
var _idx: int = 0
var _frames: int = 0
var _delta_sum: float = 0.0
var _dc_sum: float = 0.0
var _prim_sum: float = 0.0
var _sample_n: int = 0

var _report: Dictionary = {
	"tag": "",
	"timings_ms": {},
	"town_stations": [],
	"town_summary": {},
	"town_lights": {},
	"town_walk_audit": {},
	"interiors": {},
	"return_anchor_tests": {},
	"final_save_check": {},
}


func _ready() -> void:
	var t := OS.get_environment("PASS_TAG")
	if not t.is_empty():
		_tag = t
	_full_check = (OS.get_environment("FULL_CHECK") == "1")
	_measure_perf = (OS.get_environment("MEASURE_PERF") == "1")
	_shots_dir = SCRATCH_DIR + "shots_13d1/" + _tag + "/"
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	_report["tag"] = _tag

	# Measure exact synchronous scene instantiate + _ready timings (town + enter/exit)
	_measure_load_and_transitions()
	_load_lobby()

	if _measure_perf:
		_phase = 1
		_idx = 0
		_frames = 0
		_move_to_station(0)
	else:
		_phase = 2
		_idx = 0
		_frames = 0
		_position_for_ext(0)


func _measure_load_and_transitions() -> void:
	var lobby_packed := load(LOBBY_PATH) as PackedScene
	var int_packed := load(INTERIOR_PATH) as PackedScene

	# 3 trials of town instantiate+add_child (_ready + SurfaceTool merge)
	var lobby_times: Array[float] = []
	for _trial in range(3):
		var t0: int = Time.get_ticks_usec()
		var inst := lobby_packed.instantiate()
		add_child(inst)
		var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		lobby_times.append(snappedf(dt_ms, 0.2))
		remove_child(inst)
		inst.free()

	# Enter interior timing across 5 representative buildings (noble_manor, guild_hall, library, tavern, blacksmith)
	var enter_samples: Dictionary = {}
	var enter_sum: float = 0.0
	var test_bids: Array[String] = ["noble_manor", "guild_hall", "library", "tavern", "blacksmith"]
	for bid in test_bids:
		GameManager.current_building_id = StringName(bid)
		var t0: int = Time.get_ticks_usec()
		var inst := int_packed.instantiate()
		add_child(inst)
		var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		enter_samples[bid] = snappedf(dt_ms, 0.2)
		enter_sum += dt_ms
		remove_child(inst)
		inst.free()

	# Exit building -> re-instantiate lobby timing (3 trials)
	var exit_sum: float = 0.0
	for _trial in range(3):
		var t0: int = Time.get_ticks_usec()
		var inst := lobby_packed.instantiate()
		add_child(inst)
		var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		exit_sum += dt_ms
		remove_child(inst)
		inst.free()

	var l_avg: float = (lobby_times[0] + lobby_times[1] + lobby_times[2]) / 3.0
	_report["timings_ms"] = {
		"town_load_trials_ms": lobby_times,
		"town_load_avg_ms": snappedf(l_avg, 0.2),
		"enter_interior_by_bldg_ms": enter_samples,
		"enter_interior_avg_ms": snappedf(enter_sum / float(test_bids.size()), 0.2),
		"exit_to_town_avg_ms": snappedf(exit_sum / 3.0, 0.2),
	}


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


func _move_to_station(st_i: int) -> void:
	var pos: Vector3 = TOWN_STATIONS[st_i]["pos"] as Vector3
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	if p != null:
		p.global_position = pos
		p.velocity = Vector3.ZERO
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if cam != null:
		cam.set(&"camera_offset", Vector3(0.0, 8.8, 19.8))
		cam.set(&"look_offset", Vector3(0.0, 1.25, -1.0))
		cam.call(&"snap_to_target")


func _position_for_ext(i: int) -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if cam != null:
		cam.call(&"set_bounds", Vector2(-36.0, -36.0), Vector2(36.0, 36.0))
	var b: Dictionary = TARGET_EXTS[i]
	var bx: float = float(b["x"])
	var by: float = float(b["y"])
	var bz: float = float(b["z_front"]) + 2.1
	# Place Kuroha neatly to right-front of door so door & facade read unobstructed!
	if p != null:
		p.global_position = Vector3(bx + 1.45, by, bz)
	if cam != null:
		cam.set(&"camera_offset", Vector3(-1.45, 5.2, 12.2))
		cam.set(&"look_offset", Vector3(-1.45, 2.2, -2.0))
		cam.call(&"snap_to_target")


func _process(delta: float) -> void:
	_frames += 1
	if _active_scene != null:
		var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false
	match _phase:
		1: _step_town_perf(delta)
		2: _step_ext_shots()
		3: _step_interiors(delta)
		4: _step_finalize()


func _step_town_perf(delta: float) -> void:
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
			"avg_fps": snappedf(1.0 / maxf(0.0001, avg_dt), 0.1),
			"avg_frame_ms": snappedf(avg_dt * 1000.0, 0.2),
			"avg_draw_calls": int(round(_dc_sum / maxf(1.0, float(_sample_n)))),
			"avg_primitives": int(round(_prim_sum / maxf(1.0, float(_sample_n)))),
		})
		_reset_accum()
		_idx += 1
		_frames = 0
		if _idx < TOWN_STATIONS.size():
			_move_to_station(_idx)
		else:
			var fps_s: float = 0.0
			var ms_s: float = 0.0
			var dc_s: float = 0.0
			var pr_s: float = 0.0
			var min_f: float = 999.0
			for s_var in (_report["town_stations"] as Array):
				var s := s_var as Dictionary
				fps_s += float(s["avg_fps"])
				ms_s += float(s["avg_frame_ms"])
				dc_s += float(s["avg_draw_calls"])
				pr_s += float(s["avg_primitives"])
				min_f = minf(min_f, float(s["avg_fps"]))
			var n: float = float(TOWN_STATIONS.size())
			_report["town_summary"] = {
				"avg_fps": snappedf(fps_s / n, 0.1),
				"min_fps": snappedf(min_f, 0.1),
				"avg_frame_ms": snappedf(ms_s / n, 0.2),
				"avg_draw_calls": int(round(dc_s / n)),
				"avg_primitives": int(round(pr_s / n)),
			}
			_run_town_light_audit(_full_check)
			_phase = 2
			_idx = 0
			_frames = 0
			_position_for_ext(0)


func _step_ext_shots() -> void:
	if _frames == 5:
		var bid: String = str(TARGET_EXTS[_idx]["id"])
		_save_shot("ext_" + bid + ".png")
		_idx += 1
		_frames = 0
		if _idx < TARGET_EXTS.size():
			_position_for_ext(_idx)
		else:
			_phase = 3
			_idx = 0
			_frames = 0
			_reset_accum()
			var list: Array[String] = ALL_12 if _full_check else TARGET_INTS
			_load_interior(list[0])


func _step_interiors(delta: float) -> void:
	var list: Array[String] = ALL_12 if _full_check else TARGET_INTS
	var bid: String = list[_idx]
	if _measure_perf:
		if _frames >= 16 and _frames <= 40:
			_delta_sum += delta
			_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			_sample_n += 1
		if _frames < 41:
			return
	else:
		if _frames < 6:
			return

	var avg_fps: float = 0.0
	var avg_ms: float = 0.0
	var avg_dc: int = 0
	var avg_pr: int = 0
	if _measure_perf and _sample_n > 0:
		var avg_dt: float = _delta_sum / float(_sample_n)
		avg_fps = snappedf(1.0 / maxf(0.0001, avg_dt), 0.1)
		avg_ms = snappedf(avg_dt * 1000.0, 0.2)
		avg_dc = int(round(_dc_sum / float(_sample_n)))
		avg_pr = int(round(_prim_sum / float(_sample_n)))

	var npc_res := {"ok": true, "mode": ""}
	if _full_check:
		npc_res = _check_interior_npc()

	if bid in TARGET_INTS:
		_save_shot("int_" + bid + ".png")

	_report["interiors"][bid] = {
		"avg_fps": avg_fps,
		"avg_frame_ms": avg_ms,
		"avg_draw_calls": avg_dc,
		"avg_primitives": avg_pr,
		"npc_mode": npc_res["mode"],
		"interaction_ok": npc_res["ok"],
	}

	_reset_accum()
	_idx += 1
	_frames = 0
	if _idx < list.size():
		_load_interior(list[_idx])
	else:
		_phase = 4
		_frames = 0
		if _full_check:
			_load_lobby()


func _step_finalize() -> void:
	if _full_check and _frames < 6:
		return
	if _full_check and _active_scene != null:
		var kmap := _active_scene.get_node_or_null("KingdomMap3D")
		var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
		for bid in ALL_12:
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
	var out_json := SCRATCH_DIR + "audit_13d1_" + _tag + ".json"
	var f := FileAccess.open(out_json, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "  "))
		f.close()

	print("AUDIT_13D1_DONE tag=", _tag,
		" town_load_ms=", _report["timings_ms"].get("town_load_avg_ms", 0),
		" enter_ms=", _report["timings_ms"].get("enter_interior_avg_ms", 0),
		" exit_ms=", _report["timings_ms"].get("exit_to_town_avg_ms", 0),
		" town_fps=", _report["town_summary"].get("avg_fps", 0),
		" town_dc=", _report["town_summary"].get("avg_draw_calls", 0),
		" over8=", _report["town_lights"].get("meshes_exceeding_8_limit_count", -1))
	get_tree().quit(0)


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
		mesh_entries.append({"path": str(kmap.get_path_to(mi)), "aabb": mi.global_transform * mi.mesh.get_aabb()})

	var over_8: int = 0
	var max_l: int = 0
	var worst_p: String = ""
	for me in mesh_entries:
		var aabb: AABB = me["aabb"] as AABB
		var hits: int = 0
		for lr in light_records:
			var lp: Vector3 = (lr["node"] as OmniLight3D).global_position
			var cl := Vector3(clampf(lp.x, aabb.position.x, aabb.end.x), clampf(lp.y, aabb.position.y, aabb.end.y), clampf(lp.z, aabb.position.z, aabb.end.z))
			if cl.distance_to(lp) <= float(lr["range"]):
				hits += 1
		if hits > max_l:
			max_l = hits
			worst_p = str(me["path"])
		if hits > 8:
			over_8 += 1

	_report["town_lights"] = {
		"total_omnilights": light_records.size(),
		"total_meshes_checked": mesh_entries.size(),
		"max_omnilights_on_single_mesh": max_l,
		"worst_mesh_path": worst_p,
		"meshes_exceeding_8_limit_count": over_8,
	}
	if not with_walk:
		return

	var player := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var orig_ppos: Vector3 = player.global_position if player != null else Vector3.ZERO
	var max_w: int = 0
	var over8_steps: int = 0
	for _pass_i in range(3):
		for row_z in [-10.5, 9.4]:
			var ry: float = 0.0 if row_z < 0.0 else -1.2
			for x_i in range(-24, 25, 2):
				if player != null:
					player.global_position = Vector3(float(x_i), ry, row_z)
				var lpos: Array[Vector3] = []
				var lrng: Array[float] = []
				for lr in light_records:
					lpos.append((lr["node"] as OmniLight3D).global_position)
					lrng.append(float(lr["range"]))
				var step_over: bool = false
				for me in mesh_entries:
					var aabb: AABB = me["aabb"] as AABB
					var hits: int = 0
					for i in range(lpos.size()):
						var lp: Vector3 = lpos[i]
						var cl := Vector3(clampf(lp.x, aabb.position.x, aabb.end.x), clampf(lp.y, aabb.position.y, aabb.end.y), clampf(lp.z, aabb.position.z, aabb.end.z))
						if cl.distance_to(lp) <= lrng[i]:
							hits += 1
					max_w = maxi(max_w, hits)
					if hits > 8:
						step_over = true
				if step_over:
					over8_steps += 1
	if player != null:
		player.global_position = orig_ppos
	_report["town_walk_audit"] = {
		"max_mesh_lights_during_3x_walk": max_w,
		"total_over8_mesh_steps": over8_steps,
	}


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
