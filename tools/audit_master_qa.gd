extends Node

# Reusable Master QA Audit Harness for Nocturne Seal (Tahap 15A & Final QA)
# Env vars:
#   NOCTURNE_NO_SAVE=1  (required to protect user save)
#   PASS_TAG=before|after|qa
#   OUT_SUBDIR=shots_15a
#   MEASURE_PERF=1      (4 town stations + 12 interiors VSync-60Hz FPS/DC/prims)
#   FULL_CHECK=1        (lights <= 8 static+3x walk, 12/12 ReturnAnchor, 12/12 NPC + Borin enhance)
#   STRESS_100=1        (100 random enter-exit cycles across 12 buildings w/ memory + state check)
#
# Consistent capture protocol:
# - Forces DisplayServer.VSYNC_ENABLED (60 Hz)
# - Waits >= 30 warm-up frames before taking screenshots
# - Uses 40-frame VSync-locked sampling window for FPS, draw calls, and primitives

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const SCRATCH_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/"

const ALL_12_EXTS: Array[Dictionary] = [
	{"id": "tavern", "x": -20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "blacksmith", "x": -13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "noble_manor", "x": -6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "guild_hall", "x": 6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "library", "x": 13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "market_hall", "x": 20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "cottage_sw", "x": -20.6, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_sw", "x": -13.4, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "armory", "x": -6.2, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "apothecary", "x": 6.2, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_se", "x": 13.4, "y": -1.2, "z_front": 7.4, "row": "lower"},
	{"id": "cottage_se", "x": 20.6, "y": -1.2, "z_front": 7.4, "row": "lower"},
]

const ALL_12_IDS: Array[String] = [
	"tavern", "blacksmith", "noble_manor", "guild_hall", "library", "market_hall",
	"cottage_sw", "house_sw", "armory", "apothecary", "house_se", "cottage_se",
]

const TOWN_STATIONS: Array[Dictionary] = [
	{"id": "spawn", "label": "Spawn (x=0, Atas)", "pos": Vector3(0.0, 0.0, -8.8)},
	{"id": "west_upper", "label": "Barat Atas (x=-20)", "pos": Vector3(-20.0, 0.0, -8.8)},
	{"id": "east_upper", "label": "Timur Atas (x=+20)", "pos": Vector3(20.0, 0.0, -8.8)},
	{"id": "center_lower", "label": "Pusat Bawah (x=0)", "pos": Vector3(0.0, -1.2, 10.2)},
]

const WARMUP_FRAMES := 30
const SAMPLE_FRAMES := 40

var _tag: String = "before"
var _out_subdir: String = "shots_15a"
var _measure_perf: bool = false
var _full_check: bool = false
var _stress_100: bool = false
var _shots_dir: String = ""
var _active_scene: Node = null
var _entrances_by_id: Dictionary = {}

# Phases:
# 1 = Town 4 stations perf (+ lights & ReturnAnchor if _full_check)
# 2 = Capture all 12 exteriors (uniform camera, >=30 warmup frames each)
# 3 = Capture all 12 interiors (+ VSync-60Hz perf if _measure_perf, NPC+enhance if _full_check)
# 4 = 100-cycle random enter/exit endurance stress test (if _stress_100)
# 5 = Finalize JSON & quit
var _phase: int = 1
var _idx: int = 0
var _frames: int = 0
var _delta_sum: float = 0.0
var _dc_sum: float = 0.0
var _prim_sum: float = 0.0
var _sample_n: int = 0

# Stress test state
var _stress_rng: RandomNumberGenerator = null
var _stress_cycle: int = 0
var _stress_substep: int = 0 # 0 = enter interior, 1 = verify & exit to preserved lobby, 2 = verify lobby state
var _stress_lobby: Node = null
var _stress_cur_bid: String = ""
var _stress_cur_ret: Vector2 = Vector2.ZERO
var _stress_checkpoints: Array[Dictionary] = []
var _stress_pos_ok: int = 0
var _stress_cam_ok: int = 0
var _stress_npc_ok: int = 0
var _stress_dlg_ok: int = 0
var _stress_dlg_trials: int = 0
var _stress_exit_ms_sum: float = 0.0
var _stress_enter_ms_sum: float = 0.0
var _stress_failures: Array[String] = []

var _report: Dictionary = {
	"tag": "",
	"vsync_mode": 0,
	"warmup_frames": WARMUP_FRAMES,
	"sample_frames": SAMPLE_FRAMES,
	"town_stations": [],
	"town_summary": {},
	"town_lights": {},
	"town_walk_audit": {},
	"ext_luma": {},
	"interiors": {},
	"return_anchor_tests": {},
	"stress_100": {},
	"final_save_check": {},
}


func _ready() -> void:
	# Strictly enforce hardware VSync 60 Hz ONLY (Engine.max_fps = 0 so software sleep never fights DWM VSync!)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	Engine.max_fps = 0

	var t := OS.get_environment("PASS_TAG")
	if not t.is_empty():
		_tag = t
	var sub := OS.get_environment("OUT_SUBDIR")
	if not sub.is_empty():
		_out_subdir = sub
	_measure_perf = (OS.get_environment("MEASURE_PERF") == "1")
	_full_check = (OS.get_environment("FULL_CHECK") == "1")
	_stress_100 = (OS.get_environment("STRESS_100") == "1")

	_shots_dir = SCRATCH_DIR + _out_subdir + "/" + _tag + "/"
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	_report["tag"] = _tag
	_report["vsync_mode"] = DisplayServer.window_get_vsync_mode()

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


func _load_lobby() -> void:
	if _active_scene != null and is_instance_valid(_active_scene):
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
	if _active_scene != null and is_instance_valid(_active_scene):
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
	var b: Dictionary = ALL_12_EXTS[i]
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
	if _active_scene != null and is_instance_valid(_active_scene):
		var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false
	match _phase:
		1: _step_town_perf(delta)
		2: _step_ext_shots()
		3: _step_interiors(delta)
		4: _step_stress_100()
		5: _step_finalize()


func _step_town_perf(delta: float) -> void:
	# Extra 45-frame initial cold-launch settle on station 0 so OpenGL shader compilation never pollutes Spawn FPS
	var start_f: int = (WARMUP_FRAMES + 45) if _idx == 0 else WARMUP_FRAMES
	if _frames >= start_f and _frames < start_f + SAMPLE_FRAMES:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1
	if _frames == start_f + SAMPLE_FRAMES:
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
	# Wait full WARMUP_FRAMES (30) before screenshot for consistent lighting & animation settling
	if _frames == WARMUP_FRAMES:
		var bid: String = str(ALL_12_EXTS[_idx]["id"])
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shots_dir + "ext_" + bid + ".png")
			(_report["ext_luma"] as Dictionary)[bid] = _compute_center_luma(img)
		_idx += 1
		_frames = 0
		if _idx < ALL_12_EXTS.size():
			_position_for_ext(_idx)
		else:
			_phase = 3
			_idx = 0
			_frames = 0
			_reset_accum()
			_load_interior(ALL_12_IDS[0])


func _step_interiors(delta: float) -> void:
	var bid: String = ALL_12_IDS[_idx]
	# Isolate screenshot I/O (frame 30) from pure rendering FPS/DC sampling (frames 36..75)!
	var perf_start: int = WARMUP_FRAMES + 6
	var perf_end: int = perf_start + SAMPLE_FRAMES
	var sample_end: int = perf_end if _measure_perf else WARMUP_FRAMES

	if _measure_perf and _frames >= perf_start and _frames < perf_end:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1

	var int_luma: float = -1.0
	if _frames == WARMUP_FRAMES:
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shots_dir + "int_" + bid + ".png")
			int_luma = _compute_center_luma(img)
			if not (_report["interiors"] as Dictionary).has(bid):
				(_report["interiors"] as Dictionary)[bid] = {}
			((_report["interiors"] as Dictionary)[bid] as Dictionary)["center_luma"] = int_luma

	if _frames == sample_end:
		var entry: Dictionary = (_report["interiors"] as Dictionary).get(bid, {})
		if _measure_perf:
			var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
			entry["avg_fps"] = snappedf(1.0 / maxf(0.0001, avg_dt), 0.1)
			entry["avg_frame_ms"] = snappedf(avg_dt * 1000.0, 0.2)
			entry["avg_draw_calls"] = int(round(_dc_sum / maxf(1.0, float(_sample_n))))
			entry["avg_primitives"] = int(round(_prim_sum / maxf(1.0, float(_sample_n))))
		if _full_check:
			entry["npc_ok"] = _verify_interior_npc(bid)
		(_report["interiors"] as Dictionary)[bid] = entry

		_reset_accum()
		_idx += 1
		_frames = 0
		if _idx < ALL_12_IDS.size():
			_load_interior(ALL_12_IDS[_idx])
		else:
			if _stress_100:
				_begin_stress_100()
			else:
				_phase = 5
				_frames = 0


func _begin_stress_100() -> void:
	if _active_scene != null and is_instance_valid(_active_scene):
		remove_child(_active_scene)
		_active_scene.free()
		_active_scene = null
	GameManager.clear_stashed_lobby()
	var lobby_packed := load(LOBBY_PATH) as PackedScene
	_stress_lobby = lobby_packed.instantiate()
	add_child(_stress_lobby)
	var fade := _stress_lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	_stress_rng = RandomNumberGenerator.new()
	_stress_rng.seed = 20261501
	_stress_cycle = 0
	_stress_substep = 0
	_stress_checkpoints.clear()
	_stress_checkpoints.append(_snapshot_memory(0))
	_phase = 4
	_frames = 0


func _step_stress_100() -> void:
	if _stress_cycle >= 100:
		_stress_checkpoints.append(_snapshot_memory(100))
		if _stress_lobby != null and is_instance_valid(_stress_lobby):
			remove_child(_stress_lobby)
			_stress_lobby.free()
			_stress_lobby = null
		GameManager.clear_stashed_lobby()
		var start_mem: Dictionary = _stress_checkpoints[0]
		var end_mem: Dictionary = _stress_checkpoints[_stress_checkpoints.size() - 1]
		_report["stress_100"] = {
			"cycles": 100,
			"checkpoints": _stress_checkpoints,
			"start_static_mb": start_mem["static_mb"],
			"end_static_mb": end_mem["static_mb"],
			"delta_static_mb": snappedf(float(end_mem["static_mb"]) - float(start_mem["static_mb"]), 0.02),
			"start_objects": start_mem["objects"],
			"end_objects": end_mem["objects"],
			"delta_objects": int(end_mem["objects"]) - int(start_mem["objects"]),
			"end_orphans": end_mem["orphans"],
			"pos_ok": _stress_pos_ok,
			"cam_ok": _stress_cam_ok,
			"npc_ok": _stress_npc_ok,
			"dlg_ok": _stress_dlg_ok,
			"dlg_trials": _stress_dlg_trials,
			"avg_enter_ms": snappedf(_stress_enter_ms_sum / 100.0, 0.2),
			"avg_exit_ms": snappedf(_stress_exit_ms_sum / 100.0, 0.2),
			"failures": _stress_failures,
		}
		_phase = 5
		_frames = 0
		return

	if _stress_substep == 0:
		# Pick random building among all 12, detach & stash lobby in GameManager, instantiate interior
		var pick_idx: int = _stress_rng.randi_range(0, ALL_12_IDS.size() - 1)
		_stress_cur_bid = ALL_12_IDS[pick_idx]
		var entry: Dictionary = _entrances_by_id.get(_stress_cur_bid, {})
		_stress_cur_ret = entry.get("return_pos", Vector2(0.0, -8.8)) as Vector2

		GameManager.current_building_id = StringName(_stress_cur_bid)
		GameManager.lobby_return_pos = _stress_cur_ret

		var t0: int = Time.get_ticks_usec()
		remove_child(_stress_lobby)
		GameManager.stash_lobby_node(_stress_lobby)
		var int_packed := load(INTERIOR_PATH) as PackedScene
		_active_scene = int_packed.instantiate()
		add_child(_active_scene)
		var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false
		_stress_enter_ms_sum += float(Time.get_ticks_usec() - t0) / 1000.0
		_stress_substep = 1
	elif _stress_substep == 1:
		# Test interior dialogue/shop modal on every 5th cycle (20 full UI checks across 100 cycles!)
		if (_stress_cycle % 5) == 0:
			_stress_dlg_trials += 1
			var w := _active_scene.get_node_or_null("World")
			var opened: bool = false
			if w != null:
				for ch in w.get_children():
					if ch.has_signal(&"interacted") and not bool(ch.get(&"is_door")):
						var mode: StringName = ch.get(&"interaction_mode")
						if mode == &"dialogue":
							var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox")
							if dlg != null and dlg.has_method(&"start_dialogue"):
								dlg.call(&"start_dialogue", str(ch.get(&"dialogue_id")))
								opened = dlg.visible
								dlg.visible = false
						else:
							var shop := _active_scene.get_node_or_null("UILayer/KingdomShopModal")
							if shop != null and shop.has_method(&"open_mode"):
								shop.call(&"open_mode", mode)
								opened = shop.visible
								shop.visible = false
						break
			if opened:
				_stress_dlg_ok += 1
			else:
				_stress_failures.append("cycle_%d_dlg_fail_%s" % [_stress_cycle, _stress_cur_bid])

		# Exit interior -> restore stashed lobby
		var te0: int = Time.get_ticks_usec()
		remove_child(_active_scene)
		_active_scene.free()
		_active_scene = null
		_stress_lobby = GameManager.pop_stashed_lobby_node()
		add_child(_stress_lobby)
		if _stress_lobby.has_method(&"on_return_from_building"):
			_stress_lobby.call(&"on_return_from_building")
		var fade := _stress_lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false
		_stress_exit_ms_sum += float(Time.get_ticks_usec() - te0) / 1000.0
		_stress_substep = 2
	else:
		# Verify restored town state: player at ReturnAnchor, camera snapped, >= 12 doors + street NPCs
		var p := _stress_lobby.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
		var cam := _stress_lobby.get_node_or_null("HD2DCamera3D") as Camera3D
		var w := _stress_lobby.get_node_or_null("World")
		var pos_err: float = 999.0
		if p != null:
			pos_err = Vector2(p.global_position.x, p.global_position.z).distance_to(_stress_cur_ret)
		if pos_err <= 0.08:
			_stress_pos_ok += 1
		else:
			_stress_failures.append("cycle_%d_pos_err_%.2f" % [_stress_cycle, pos_err])

		var cam_ok: bool = (cam != null and p != null and cam.global_position.distance_to(p.global_position) < 35.0 and is_finite(cam.global_position.x))
		if cam_ok:
			_stress_cam_ok += 1
		else:
			_stress_failures.append("cycle_%d_cam_fail" % _stress_cycle)

		var interactables: int = 0
		if w != null:
			for ch in w.get_children():
				if ch.has_signal(&"interacted"):
					interactables += 1
		if interactables >= 12:
			_stress_npc_ok += 1
		else:
			_stress_failures.append("cycle_%d_npc_count_%d" % [_stress_cycle, interactables])

		_stress_cycle += 1
		if _stress_cycle in [25, 50, 75]:
			_stress_checkpoints.append(_snapshot_memory(_stress_cycle))
		_stress_substep = 0


func _snapshot_memory(cycle: int) -> Dictionary:
	var static_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	return {
		"cycle": cycle,
		"static_mb": snappedf(static_bytes / (1024.0 * 1024.0), 0.02),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
	}


func _compute_center_luma(img: Image) -> float:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var x0: int = int(float(w) * 0.25)
	var x1: int = int(float(w) * 0.75)
	var y0: int = int(float(h) * 0.22)
	var y1: int = int(float(h) * 0.78)
	var s: float = 0.0
	var n: int = 0
	for y in range(y0, y1, 4):
		for x in range(x0, x1, 4):
			var c: Color = img.get_pixel(x, y)
			s += (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) * 255.0
			n += 1
	return snappedf(s / maxf(1.0, float(n)), 0.1)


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
	for bid in ALL_12_IDS:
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
	_report["return_anchor_tests"] = {"passed": passed, "total": ALL_12_IDS.size(), "details": details}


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
	var out_path := SCRATCH_DIR + "audit_master_" + _tag + ".json"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "\t"))
		f.close()
	print("AUDIT_MASTER_QA_DONE tag=", _tag, " out=", out_path)
	get_tree().quit(0)
