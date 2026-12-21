extends Node

# Tahap 13D-2 Audit Harness:
# - Captures identical before/after screenshots for Catatan 13D-1 (cottage_sw ext, apothecary ext)
#   and Tahap 13D-2 buildings 7-12 (cottage_se ext/int, market_hall int, library ext/int,
#   noble_manor int, blacksmith int, tavern ext/int).
# - Measures town load (cold & warm), enter interior, and real exit_building_to_lobby transition.
# - Measures town 4 stations + 7 interiors (6 target + house_se re-measure) FPS, DC, primitives.
# - When FULL_CHECK=1: runs lights <= 8 (static + 3x walk), 12/12 ReturnAnchor, 12/12 NPC + Borin enhance.

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const SCRATCH_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/"

const TARGET_EXTS: Array[Dictionary] = [
	{"id": "cottage_sw", "x": -20.6, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "apothecary", "x": 6.2, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "cottage_se", "x": 20.6, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "library", "x": 13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "tavern", "x": -20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
]

const TARGET_INTS: Array[String] = [
	"house_se", "cottage_se", "market_hall", "library", "noble_manor", "blacksmith", "tavern"
]

const SHOT_INTS: Array[String] = [
	"cottage_se", "market_hall", "library", "noble_manor", "blacksmith", "tavern"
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
	_shots_dir = SCRATCH_DIR + "shots_13d2/" + _tag + "/"
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	_report["tag"] = _tag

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

	# 1. Cold first town load (builds town & populates caches)
	var t_cold0: int = Time.get_ticks_usec()
	var lobby_cold := lobby_packed.instantiate()
	add_child(lobby_cold)
	var cold_town_ms: float = float(Time.get_ticks_usec() - t_cold0) / 1000.0

	# 2. Warm town reload (3 trials of fresh instantiate after cache is populated)
	remove_child(lobby_cold)
	lobby_cold.free()
	var warm_trials: Array[float] = []
	for _trial in range(3):
		var tw0: int = Time.get_ticks_usec()
		var inst := lobby_packed.instantiate()
		add_child(inst)
		var dt_ms: float = float(Time.get_ticks_usec() - tw0) / 1000.0
		warm_trials.append(snappedf(dt_ms, 0.2))
		remove_child(inst)
		inst.free()

	# 3. Enter interior across 5 representative buildings
	var enter_samples: Dictionary = {}
	var enter_sum: float = 0.0
	var test_bids: Array[String] = ["noble_manor", "guild_hall", "library", "tavern", "blacksmith"]
	for bid in test_bids:
		GameManager.current_building_id = StringName(bid)
		var ti0: int = Time.get_ticks_usec()
		var inst := int_packed.instantiate()
		add_child(inst)
		var dt_ms: float = float(Time.get_ticks_usec() - ti0) / 1000.0
		enter_samples[bid] = snappedf(dt_ms, 0.2)
		enter_sum += dt_ms
		remove_child(inst)
		inst.free()

	# 4. Real building exit -> town transition (3 trials):
	#    If GameManager supports lobby preservation (stash_lobby_for_interior / restore_stashed_lobby),
	#    measure the EXACT real enter->exit re-attach cost; otherwise measure standard reload!
	var exit_trials: Array[float] = []
	var has_preserve: bool = GameManager.has_method(&"stash_lobby_node") and GameManager.has_method(&"pop_stashed_lobby_node")
	if has_preserve:
		var live_lobby := lobby_packed.instantiate()
		add_child(live_lobby)
		for bid_i in range(3):
			var bid: String = test_bids[bid_i]
			GameManager.current_building_id = StringName(bid)
			GameManager.lobby_return_pos = Vector2(0.0, -8.8)
			# Simulate entering building (detach lobby & stash in GameManager)
			remove_child(live_lobby)
			GameManager.call(&"stash_lobby_node", live_lobby)
			var int_inst := int_packed.instantiate()
			add_child(int_inst)
			# Measure EXACT exit_building_to_lobby restoration cost!
			var te0: int = Time.get_ticks_usec()
			remove_child(int_inst)
			int_inst.free()
			var restored := GameManager.call(&"pop_stashed_lobby_node") as Node
			add_child(restored)
			if restored.has_method(&"on_return_from_building"):
				restored.call(&"on_return_from_building")
			var dt_ms: float = float(Time.get_ticks_usec() - te0) / 1000.0
			exit_trials.append(snappedf(dt_ms, 0.2))
			live_lobby = restored
		remove_child(live_lobby)
		live_lobby.free()
	else:
		for _trial in range(3):
			var te0: int = Time.get_ticks_usec()
			var inst := lobby_packed.instantiate()
			add_child(inst)
			var dt_ms: float = float(Time.get_ticks_usec() - te0) / 1000.0
			exit_trials.append(snappedf(dt_ms, 0.2))
			remove_child(inst)
			inst.free()

	var warm_avg: float = (warm_trials[0] + warm_trials[1] + warm_trials[2]) / 3.0
	var exit_avg: float = (exit_trials[0] + exit_trials[1] + exit_trials[2]) / 3.0
	_report["timings_ms"] = {
		"town_cold_ms": snappedf(cold_town_ms, 0.2),
		"town_warm_trials_ms": warm_trials,
		"town_warm_avg_ms": snappedf(warm_avg, 0.2),
		"enter_interior_by_bldg_ms": enter_samples,
		"enter_interior_avg_ms": snappedf(enter_sum / float(test_bids.size()), 0.2),
		"exit_to_town_trials_ms": exit_trials,
		"exit_to_town_avg_ms": snappedf(exit_avg, 0.2),
		"uses_preserved_lobby": has_preserve,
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
	if _frames >= 18 and _frames <= 57:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1
	if _frames == 58:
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
			if _full_check:
				_audit_town_lights()
				_audit_return_anchors()
			_phase = 2
			_idx = 0
			_frames = 0
			_position_for_ext(0)


func _step_ext_shots() -> void:
	if _frames == 8:
		var bid: String = str(TARGET_EXTS[_idx]["id"])
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shots_dir + "ext_" + bid + ".png")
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
	var is_target: bool = TARGET_INTS.has(bid)
	var is_shot: bool = SHOT_INTS.has(bid)

	# Longer 40-frame VSync sampling window after 22 warm-up frames so single-tick jitter vanishes!
	var sample_end: int = 62 if (_measure_perf and is_target) else 10
	if _measure_perf and is_target and _frames >= 22 and _frames <= 61:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1

	if _frames == 10 and is_shot:
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shots_dir + "int_" + bid + ".png")

	if _frames == sample_end:
		var entry: Dictionary = {}
		if _measure_perf and is_target:
			var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
			entry["avg_fps"] = snappedf(1.0 / maxf(0.0001, avg_dt), 0.1)
			entry["avg_frame_ms"] = snappedf(avg_dt * 1000.0, 0.2)
			entry["avg_draw_calls"] = int(round(_dc_sum / maxf(1.0, float(_sample_n))))
			entry["avg_primitives"] = int(round(_prim_sum / maxf(1.0, float(_sample_n))))
		if _full_check:
			entry["npc_ok"] = _verify_interior_npc(bid)
		if not entry.is_empty():
			(_report["interiors"] as Dictionary)[bid] = entry

		_reset_accum()
		_idx += 1
		_frames = 0
		if _idx < list.size():
			_load_interior(list[_idx])
		else:
			_phase = 4
			_frames = 0


func _verify_interior_npc(bid: String) -> Dictionary:
	var w := _active_scene.get_node_or_null("World")
	var npc_name: String = ""
	var mode: String = ""
	var enhance_ok: bool = false
	if w != null:
		for ch in w.get_children():
			if ch.has_signal(&"interacted") and not bool(ch.get(&"is_door")):
				npc_name = str(ch.get(&"npc_name"))
				mode = str(ch.get(&"interaction_mode"))
				if bid == "blacksmith" and mode == "enhance":
					var shop := _active_scene.get_node_or_null("UILayer/KingdomShopModal")
					if shop != null and shop.has_method(&"open_mode"):
						shop.call(&"open_mode", &"enhance")
						enhance_ok = shop.visible
						shop.visible = false
				break
	return {"npc_name": npc_name, "mode": mode, "ok": not npc_name.is_empty(), "enhance_modal_ok": enhance_ok}


func _audit_return_anchors() -> void:
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var passed: int = 0
	var details: Dictionary = {}
	for bid in ALL_12:
		if not _entrances_by_id.has(bid):
			details[bid] = {"ok": false}
			continue
		var e: Dictionary = _entrances_by_id[bid]
		var rp: Vector2 = e["return_pos"] as Vector2
		var gy: float = float(kmap.call(&"get_ground_y_for_z", rp.y)) if kmap != null else 0.0
		if p != null:
			p.global_position = Vector3(rp.x, gy, rp.y)
		var ok: bool = is_finite(rp.x) and is_finite(rp.y) and absf(rp.x) < 26.0
		if ok:
			passed += 1
		details[bid] = {"return_pos": [snappedf(rp.x, 0.02), snappedf(rp.y, 0.02)], "ok": ok}
	_report["return_anchor_tests"] = {"passed": passed, "total": ALL_12.size(), "details": details}


func _audit_town_lights() -> void:
	var lights: Array[OmniLight3D] = []
	var meshes: Array[MeshInstance3D] = []
	_collect_nodes(_active_scene, lights, meshes)
	var player_light := _active_scene.get_node_or_null("World/LobbyPlayer3D/LanternLight") as OmniLight3D

	var static_over: int = 0
	var static_max: int = 0
	for mi in meshes:
		if not mi.visible or mi.mesh == null:
			continue
		var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
		var cnt: int = 0
		for l in lights:
			if l == player_light or not l.visible:
				continue
			if _aabb_sphere_hit(aabb, l.global_position, l.omni_range):
				cnt += 1
		static_max = maxi(static_max, cnt)
		if cnt > 8:
			static_over += 1

	var walk_max: int = 0
	var walk_swaps: int = 0
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	if p != null and player_light != null:
		for _lap in range(3):
			for row_z in [-9.0, 10.0]:
				var gy: float = 0.0 if row_z < 0.0 else -1.2
				for xi in range(-24, 25, 2):
					p.global_position = Vector3(float(xi), gy, row_z)
					for mi in meshes:
						if not mi.visible or mi.mesh == null:
							continue
						var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
						var cnt: int = 0
						for l in lights:
							if not l.visible:
								continue
							if _aabb_sphere_hit(aabb, l.global_position, l.omni_range):
								cnt += 1
						walk_max = maxi(walk_max, cnt)
						if cnt > 8:
							walk_swaps += 1

	_report["town_lights"] = {
		"total_omni_lights": lights.size(),
		"total_meshes": meshes.size(),
		"static_max_per_mesh": static_max,
		"static_over_8_count": static_over,
	}
	_report["town_walk_audit"] = {
		"laps": 3,
		"walk_max_per_mesh": walk_max,
		"swap_events_over_8": walk_swaps,
	}


func _collect_nodes(node: Node, lights: Array[OmniLight3D], meshes: Array[MeshInstance3D]) -> void:
	if node is OmniLight3D:
		lights.append(node as OmniLight3D)
	elif node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_nodes(ch, lights, meshes)


func _aabb_sphere_hit(aabb: AABB, center: Vector3, radius: float) -> bool:
	var closest := Vector3(
		clampf(center.x, aabb.position.x, aabb.end.x),
		clampf(center.y, aabb.position.y, aabb.end.y),
		clampf(center.z, aabb.position.z, aabb.end.z)
	)
	return closest.distance_squared_to(center) <= radius * radius


func _reset_accum() -> void:
	_delta_sum = 0.0
	_dc_sum = 0.0
	_prim_sum = 0.0
	_sample_n = 0


func _step_finalize() -> void:
	_report["final_save_check"] = {
		"gold": PlayerProgress.gold,
		"guild_level": PlayerProgress.guild_level,
		"no_save_env": OS.get_environment("NOCTURNE_NO_SAVE"),
	}
	var out_path := SCRATCH_DIR + "audit_13d2_" + _tag + ".json"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "\t"))
		f.close()
	print("AUDIT_13D2_DONE tag=", _tag, " out=", out_path)
	get_tree().quit(0)
