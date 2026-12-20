extends Node

# Tahap 13A — Read-only Full Audit across all 12 buildings (NO asset/mesh/texture modifications!)
# Captures 12 uniform-camera exteriors + 12 interiors, audits OmniLight3D & gl_compatibility 8-light/mesh limit,
# measures FPS & draw calls in town & every interior, tests 12 door enter/exit ReturnAnchors,
# opens all 12 NPC dialogues/modals (including Borin enhance), and writes JSON telemetry.

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const SCRATCH_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/"
const SHOTS_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/scratch/audit_shots/"

const BUILDING_ORDER: Array[Dictionary] = [
	# Upper Row (z_front = -12.6, y = 0.0)
	{"id": "tavern", "x": -20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "blacksmith", "x": -13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "noble_manor", "x": -6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "guild_hall", "x": 6.2, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "library", "x": 13.4, "y": 0.0, "z_front": -12.6, "row": "upper"},
	{"id": "market_hall", "x": 20.6, "y": 0.0, "z_front": -12.6, "row": "upper"},
	# Lower Row (z_front = +7.4, y = -2.2)
	{"id": "cottage_sw", "x": -20.6, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_sw", "x": -13.4, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "armory", "x": -6.2, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "apothecary", "x": 6.2, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "house_se", "x": 13.4, "y": -2.2, "z_front": 7.4, "row": "lower"},
	{"id": "cottage_se", "x": 20.6, "y": -2.2, "z_front": 7.4, "row": "lower"},
]

var _active_scene: Node = null
var _phase: int = 0
# Phase 0: Load lobby -> wait warmup -> run town light/walk/perf audit -> capture 12 exteriors one by one
# Phase 1: Iterate 12 interiors (measure FPS/draw calls, verify NPC dialogue/modal, save shot)
# Phase 2: Enter/exit ReturnAnchor verification in fresh lobby -> write JSON & quit
var _idx: int = 0
var _frames: int = 0
var _delta_sum: float = 0.0
var _dc_sum: float = 0.0
var _prim_sum: float = 0.0
var _sample_n: int = 0
var _town_audited: bool = false

var _entrances_by_id: Dictionary = {}
var _report: Dictionary = {
	"town_lights": {},
	"town_walk_audit": {},
	"town_perf": {},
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
		# Unclamp bounds ONLY for uniform same-distance contact sheet framing of edge lots (-20.6 / +20.6)
		cam.call(&"set_bounds", Vector2(-36.0, -36.0), Vector2(36.0, 36.0))

	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	if kmap != null:
		var entrances: Array = kmap.call(&"get_building_entrances")
		for e_var in entrances:
			var e := e_var as Dictionary
			var bid: String = str(e.get("id", ""))
			_entrances_by_id[bid] = e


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

	if _phase == 0:
		_process_exteriors(delta)
	elif _phase == 1:
		_process_interiors(delta)
	elif _phase == 2:
		_process_return_checks()


func _process_exteriors(delta: float) -> void:
	if not _town_audited:
		if _frames == 10:
			_run_town_light_and_mesh_audit()
		if _frames >= 12 and _frames <= 32:
			_delta_sum += delta
			_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			_sample_n += 1
		if _frames == 33:
			var avg_dt: float = _delta_sum / maxf(1.0, float(_sample_n))
			_report["town_perf"] = {
				"avg_fps": snappedf(1.0 / maxf(0.0001, avg_dt), 0.1),
				"avg_frame_ms": snappedf(avg_dt * 1000.0, 0.2),
				"avg_draw_calls": int(round(_dc_sum / maxf(1.0, float(_sample_n)))),
				"avg_primitives": int(round(_prim_sum / maxf(1.0, float(_sample_n)))),
			}
			_town_audited = true
			_idx = 0
			_frames = 0
			_position_for_exterior(BUILDING_ORDER[0])
		return

	# Wait 10 frames per exterior so proximity label & camera settle cleanly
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
			_phase = 1
			_idx = 0
			_frames = 0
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
		# Place Kuroha cleanly left of door so proximity label appears without blocking door leaf!
		p.global_position = Vector3(door_pos.x - 1.25, by, ret_v2.y)
		p.velocity = Vector3.ZERO
	if cam != null:
		# Exact identical camera distance & angle relative to EVERY building's lot center!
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
		"lot_x": float(b["x"]),
		"lot_y": float(b["y"]),
		"door_pos": [snappedf(dp.x, 0.01), snappedf(dp.y, 0.01), snappedf(dp.z, 0.01)],
		"return_pos": [snappedf(rp.x, 0.01), snappedf(rp.y, 0.01)],
		"label_y": e.get("label_y", -1.0),
		"label_z": e.get("label_z", 0.0),
		"ext_node": ext_node_name,
		"ext_omnilights": ext_lights,
		"ext_shadow_lights": ext_shadows,
		"has_standard_door_assembly": has_std_door,
	}


func _process_interiors(delta: float) -> void:
	var bid: String = str(BUILDING_ORDER[_idx]["id"])
	if _frames >= 8 and _frames <= 26:
		_delta_sum += delta
		_dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_sample_n += 1

	if _frames == 27:
		_audit_single_interior(bid)
		_save_shot("int_" + bid + ".png")
		_idx += 1
		_frames = 0
		_reset_perf_accum()
		if _idx < BUILDING_ORDER.size():
			_load_interior(str(BUILDING_ORDER[_idx]["id"]))
		else:
			_phase = 2
			_frames = 0
			_load_lobby()


func _audit_single_interior(bid: String) -> void:
	var room_root := _active_scene.get_node_or_null("RoomRoot")
	var world := _active_scene.get_node_or_null("World")
	var int_lights: int = _count_omnilights(room_root) if room_root != null else 0
	var int_shadows: int = _count_shadow_omnilights(room_root) if room_root != null else 0
	var min_xz: Vector2 = Vector2.ZERO
	var max_xz: Vector2 = Vector2.ZERO
	if room_root != null and room_root.get_child_count() > 0:
		var custom_int := room_root.get_child(0)
		var wb := custom_int.get_node_or_null("WalkBounds")
		if wb != null:
			if wb.has_meta(&"min_xz"):
				min_xz = wb.get_meta(&"min_xz") as Vector2
			if wb.has_meta(&"max_xz"):
				max_xz = wb.get_meta(&"max_xz") as Vector2

	var npc_node: Node3D = null
	var exit_node: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"interaction_mode") == &"exit_building":
				exit_node = ch as Node3D
			elif ch.has_signal(&"interacted") and not bool(ch.get(&"is_door")):
				npc_node = ch as Node3D

	var npc_name: String = ""
	var npc_sprite: String = ""
	var npc_mode: String = ""
	var npc_dlg_id: String = ""
	var interaction_ok: bool = false
	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	var shop := _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	if npc_node != null:
		npc_name = str(npc_node.get(&"npc_name"))
		npc_sprite = str(npc_node.get(&"sprite_key"))
		npc_mode = str(npc_node.get(&"interaction_mode"))
		npc_dlg_id = str(npc_node.get(&"dialogue_id"))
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
	b_entry["walk_w"] = snappedf(max_xz.x - min_xz.x, 0.01)
	b_entry["walk_d"] = snappedf(max_xz.y - min_xz.y, 0.01)
	b_entry["int_avg_fps"] = snappedf(1.0 / maxf(0.0001, avg_dt), 0.1)
	b_entry["int_avg_frame_ms"] = snappedf(avg_dt * 1000.0, 0.2)
	b_entry["int_draw_calls"] = int(round(_dc_sum / maxf(1.0, float(_sample_n))))
	b_entry["int_primitives"] = int(round(_prim_sum / maxf(1.0, float(_sample_n))))
	b_entry["npc_name"] = npc_name
	b_entry["npc_sprite"] = npc_sprite
	b_entry["npc_mode"] = npc_mode
	b_entry["npc_dialogue_id"] = npc_dlg_id
	b_entry["interaction_open"] = interaction_ok
	b_entry["has_exit_door"] = (exit_node != null)
	_report["buildings"][bid] = b_entry


func _process_return_checks() -> void:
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
			var moved: float = p.global_position.distance_to(spawn_pos)
			free_ok = (moved > 0.005)
		var z_clear: float = rp.y - dp.z
		_report["return_anchor_tests"][bid] = {
			"spawn_pos": [snappedf(spawn_pos.x, 0.01), snappedf(spawn_pos.y, 0.01), snappedf(spawn_pos.z, 0.01)],
			"z_front_of_door": snappedf(z_clear, 0.02),
			"not_stuck": free_ok,
			"ok": (z_clear >= 0.8 and free_ok),
		}

	_report["final_save_check"] = {
		"gold": PlayerProgress.gold,
		"mission": str(PlayerProgress.active_mission.get("title", "")),
	}

	var out_json := SCRATCH_DIR + "audit_12_telemetry.json"
	var f := FileAccess.open(out_json, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "  "))
		f.close()
		print("AUDIT_JSON_SAVED: ", out_json)
	print("AUDIT_DONE: total_town_lights=", _report["town_lights"].get("total_omnilights", 0), " gold=", PlayerProgress.gold)
	get_tree().quit(0)


func _run_town_light_and_mesh_audit() -> void:
	var all_lights: Array[OmniLight3D] = []
	_collect_omnilights(_active_scene, all_lights)

	var by_owner: Dictionary = {}
	var total_shadows: int = 0
	var light_records: Array[Dictionary] = []
	for l in all_lights:
		if not l.is_visible_in_tree():
			continue
		if l.shadow_enabled:
			total_shadows += 1
		var owner_tag: String = _classify_light_owner(l)
		by_owner[owner_tag] = int(by_owner.get(owner_tag, 0)) + 1
		light_records.append({
			"owner": owner_tag,
			"pos": l.global_position,
			"range": l.omni_range,
			"energy": l.light_energy,
			"shadow": l.shadow_enabled,
		})

	# Check gl_compatibility 8-OmniLight3D-per-mesh limit on ALL MeshInstance3Ds in KingdomMap3D!
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	var all_meshes: Array[MeshInstance3D] = []
	if kmap != null:
		_collect_meshes(kmap, all_meshes)

	var over_8_meshes: Array[Dictionary] = []
	var max_lights_on_any_mesh: int = 0
	var worst_mesh_name: String = ""
	var ground_meshes: Array[Dictionary] = []

	for mi in all_meshes:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
		var hit_count: int = 0
		var hit_owners: Dictionary = {}
		for lr in light_records:
			var lp: Vector3 = lr["pos"] as Vector3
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
		if hit_count > max_lights_on_any_mesh:
			max_lights_on_any_mesh = hit_count
			worst_mesh_name = str(kmap.get_path_to(mi))
		if hit_count > 8:
			over_8_meshes.append({
				"path": str(kmap.get_path_to(mi)),
				"size": [snappedf(aabb.size.x, 0.1), snappedf(aabb.size.y, 0.1), snappedf(aabb.size.z, 0.1)],
				"intersecting_omnilights": hit_count,
				"owners": hit_owners,
			})
		if aabb.size.x >= 12.0 or aabb.size.z >= 10.0:
			ground_meshes.append({
				"path": str(kmap.get_path_to(mi)),
				"size": [snappedf(aabb.size.x, 0.1), snappedf(aabb.size.y, 0.1), snappedf(aabb.size.z, 0.1)],
				"intersecting_omnilights": hit_count,
			})

	# Sort over_8_meshes descending
	over_8_meshes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["intersecting_omnilights"]) > int(b["intersecting_omnilights"])
	)

	# Walk test along Upper Row & Lower Row: check if top-8 closest lights to the biggest floor mesh or at player feet change!
	var upper_pops: int = 0
	var lower_pops: int = 0
	var max_at_player_upper: int = 0
	var max_at_player_lower: int = 0
	var prev_set_u: String = ""
	for x_i in range(-22, 23, 2):
		var pt := Vector3(float(x_i), 0.0, -10.5)
		var nearby: Array[Dictionary] = []
		for li in range(light_records.size()):
			var lr: Dictionary = light_records[li]
			var d: float = pt.distance_to(lr["pos"] as Vector3)
			if d <= float(lr["range"]):
				nearby.append({"id": li, "d": d})
		max_at_player_upper = maxi(max_at_player_upper, nearby.size())
		nearby.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
		var top8: Array[String] = []
		for k in range(mini(8, nearby.size())):
			top8.append(str(nearby[k]["id"]))
		var key_u := ",".join(top8)
		if prev_set_u != "" and key_u != prev_set_u and nearby.size() > 8:
			upper_pops += 1
		prev_set_u = key_u

	var prev_set_l: String = ""
	for x_i in range(-22, 23, 2):
		var pt := Vector3(float(x_i), -2.2, 9.4)
		var nearby: Array[Dictionary] = []
		for li in range(light_records.size()):
			var lr: Dictionary = light_records[li]
			var d: float = pt.distance_to(lr["pos"] as Vector3)
			if d <= float(lr["range"]):
				nearby.append({"id": li, "d": d})
		max_at_player_lower = maxi(max_at_player_lower, nearby.size())
		nearby.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
		var top8: Array[String] = []
		for k in range(mini(8, nearby.size())):
			top8.append(str(nearby[k]["id"]))
		var key_l := ",".join(top8)
		if prev_set_l != "" and key_l != prev_set_l and nearby.size() > 8:
			lower_pops += 1
		prev_set_l = key_l

	_report["town_lights"] = {
		"total_omnilights": light_records.size(),
		"total_shadow_omnilights": total_shadows,
		"by_owner": by_owner,
		"max_omnilights_on_single_mesh": max_lights_on_any_mesh,
		"worst_mesh_path": worst_mesh_name,
		"meshes_exceeding_8_limit_count": over_8_meshes.size(),
		"meshes_exceeding_8_top15": over_8_meshes.slice(0, 15),
		"large_ground_meshes": ground_meshes,
	}
	_report["town_walk_audit"] = {
		"upper_row_max_lights_at_feet": max_at_player_upper,
		"lower_row_max_lights_at_feet": max_at_player_lower,
		"upper_row_over8_swaps": upper_pops,
		"lower_row_over8_swaps": lower_pops,
	}


func _classify_light_owner(n: Node) -> String:
	var cur: Node = n
	while cur != null:
		var nm: String = cur.name
		if nm.ends_with("Exterior"):
			return nm
		if nm in ["StreetlampsAndBraziers", "CentralFountain", "ShrineGate", "LobbyPlayer3D"]:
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
		var out_path := SHOTS_DIR + filename
		img.save_png(out_path)
