extends RefCounted

# Non-destructive runtime/build optimization helpers for Tahap 13C / 13D-2.
# Never modifies source geometry definitions so Tahap 13D edits stay effortless.
# Caches SurfaceTool-merged ArrayMesh batches per group_tag so warm reloads skip CPU re-merging.

static var _merge_cache: Dictionary = {}


static func clear_merge_cache() -> void:
	_merge_cache.clear()


static func disable_micro_mesh_shadows(root: Node3D) -> int:
	# Turns off cast_shadow on micro-meshes (balusters, dentils, iron fence bars, dome ribs,
	# thin mullions, door straps/rings, finials, tiny tabletop props) while preserving shadows
	# for building masses, roofs, columns, chimneys, large furniture, NPCs, and large Sprite3Ds.
	if root == null:
		return 0
	var disabled: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				if _is_micro_shadow_mesh(mi):
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					disabled += 1
		for ch in cur.get_children():
			stack.append(ch)
	return disabled


static func _is_micro_shadow_mesh(mi: MeshInstance3D) -> bool:
	var m := mi.mesh
	if m is QuadMesh or m is TorusMesh:
		return true
	var sz: Vector3 = m.get_aabb().size * mi.scale.abs()
	var dims: Array[float] = [sz.x, sz.y, sz.z]
	dims.sort()
	var min_d: float = dims[0]
	var mid_d: float = dims[1]
	var max_d: float = dims[2]

	# 1. Thin rods, balusters, fence bars, dome ribs, window mullions, lantern bars, handrails
	if mid_d <= 0.14:
		return true
	# 2. Small ornaments: dentil blocks, finials, corbels, mugs, candles, tiny brackets, trim caps
	if max_d <= 0.48:
		return true
	# 3. Thin flush panels, door hardware, window sills/jambs, thin carpets/rugs, stair tread caps
	if min_d <= 0.085 and max_d <= 2.10:
		return true
	# 4. Small decorative moldings / arch voussoirs / narrow cornice strips
	if min_d <= 0.12 and mid_d <= 0.24 and max_d <= 1.25:
		return true
	return false


static func merge_static_meshes(root: Node3D, group_tag: String = "MergedStatic") -> Dictionary:
	# Non-destructive build/load static mesh merger using SurfaceTool.
	# Groups eligible static MeshInstance3D nodes inside `root` by (material, cast_shadow, vertex format).
	# Never touches colliders, lights, flames, labels, doors, anchors, NPCs, sprites, scripts,
	# transparent/additive meshes, or any node referenced by animation fields on `root`.
	if root == null or not root.is_inside_tree():
		return {"merged_source_meshes": 0, "created_batches": 0}

	var protected_ids: Dictionary = {}
	_collect_script_referenced_node_ids(root, protected_ids)

	var buckets: Dictionary = {}
	var stack: Array[Node] = []
	for ch in root.get_children():
		stack.append(ch)

	var root_inv: Transform3D = root.global_transform.affine_inverse()

	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if _is_excluded_subtree(cur, protected_ids):
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if _is_mergeable_mesh(mi, root_inv):
				var mat: Material = _get_effective_material(mi)
				var surf_arrays := mi.mesh.surface_get_arrays(0)
				var has_uv: bool = surf_arrays[Mesh.ARRAY_TEX_UV] != null
				var has_tan: bool = surf_arrays[Mesh.ARRAY_TANGENT] != null
				var has_col: bool = surf_arrays[Mesh.ARRAY_COLOR] != null
				var key: String = "%s|%d|%d|%d|%d" % [
					_material_signature(mat),
					int(mi.cast_shadow),
					1 if has_uv else 0,
					1 if has_tan else 0,
					1 if has_col else 0,
				]
				if not buckets.has(key):
					buckets[key] = {"mat": mat, "cast_shadow": mi.cast_shadow, "nodes": []}
				(buckets[key]["nodes"] as Array).append(mi)
			continue
		for ch in cur.get_children():
			stack.append(ch)

	var merged_count: int = 0
	var batch_count: int = 0
	var container := Node3D.new()
	container.name = group_tag
	root.add_child(container)

	# Fast path: reuse cached merged ArrayMesh batches for this building/interior tag (skips SurfaceTool CPU merge)
	if not group_tag.is_empty() and _merge_cache.has(group_tag):
		var cached_batches: Array = _merge_cache[group_tag] as Array
		for key in buckets.keys():
			var b: Dictionary = buckets[key]
			var nodes: Array = b["nodes"]
			if nodes.size() < 2:
				continue
			for mi_var in nodes:
				var mi := mi_var as MeshInstance3D
				if mi.get_parent() != null:
					mi.get_parent().remove_child(mi)
				mi.queue_free()
				merged_count += 1
		for cb_var in cached_batches:
			var cb: Dictionary = cb_var as Dictionary
			var batch_mi := MeshInstance3D.new()
			batch_mi.name = "Batch_%d" % batch_count
			batch_mi.mesh = cb["mesh"] as ArrayMesh
			batch_mi.material_override = cb["mat"] as Material
			batch_mi.cast_shadow = int(cb["cast_shadow"]) as GeometryInstance3D.ShadowCastingSetting
			container.add_child(batch_mi)
			batch_count += 1
		if batch_count == 0:
			container.queue_free()
		return {"merged_source_meshes": merged_count, "created_batches": batch_count, "cache_hit": true}

	var new_cache_batches: Array[Dictionary] = []
	for key in buckets.keys():
		var b: Dictionary = buckets[key]
		var nodes: Array = b["nodes"]
		if nodes.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var added_any: int = 0
		var to_remove: Array[MeshInstance3D] = []
		for mi_var in nodes:
			var mi := mi_var as MeshInstance3D
			var rel_xf: Transform3D = root_inv * mi.global_transform
			st.append_from(mi.mesh, 0, rel_xf)
			to_remove.append(mi)
			added_any += 1
		if added_any < 2:
			continue
		var merged_mesh: ArrayMesh = st.commit()
		if merged_mesh == null or merged_mesh.get_surface_count() == 0:
			continue
		var batch_mat: Material = b["mat"] as Material
		var batch_shadow: int = int(b["cast_shadow"])
		var batch_mi := MeshInstance3D.new()
		batch_mi.name = "Batch_%d" % batch_count
		batch_mi.mesh = merged_mesh
		batch_mi.material_override = batch_mat
		batch_mi.cast_shadow = batch_shadow as GeometryInstance3D.ShadowCastingSetting
		container.add_child(batch_mi)
		new_cache_batches.append({
			"mesh": merged_mesh,
			"mat": batch_mat,
			"cast_shadow": batch_shadow,
		})
		for mi in to_remove:
			if mi.get_parent() != null:
				mi.get_parent().remove_child(mi)
			mi.queue_free()
		merged_count += added_any
		batch_count += 1

	if not group_tag.is_empty() and batch_count > 0:
		_merge_cache[group_tag] = new_cache_batches
	if batch_count == 0:
		container.queue_free()
	return {"merged_source_meshes": merged_count, "created_batches": batch_count, "cache_hit": false}


static func _collect_script_referenced_node_ids(obj: Object, out_ids: Dictionary) -> void:
	if obj == null:
		return
	for prop in obj.get_property_list():
		var pname: String = str(prop.get("name", ""))
		if pname.is_empty() or not pname.begins_with("_"):
			continue
		var val: Variant = obj.get(pname)
		_extract_node_ids_from_variant(val, out_ids, 0)


static func _extract_node_ids_from_variant(val: Variant, out_ids: Dictionary, depth: int) -> void:
	if depth > 3 or val == null:
		return
	if val is Node:
		out_ids[(val as Node).get_instance_id()] = true
	elif val is Array:
		for item in (val as Array):
			_extract_node_ids_from_variant(item, out_ids, depth + 1)
	elif val is Dictionary:
		for v in (val as Dictionary).values():
			_extract_node_ids_from_variant(v, out_ids, depth + 1)


static func _is_excluded_subtree(node: Node, protected_ids: Dictionary) -> bool:
	if protected_ids.has(node.get_instance_id()):
		return true
	if node.get_script() != null:
		return true
	if node is StaticBody3D or node is CollisionShape3D or node is Light3D or node is Label3D:
		return true
	if node is Sprite3D or node is AnimatedSprite3D or node is GPUParticles3D or node is CPUParticles3D:
		return true
	var nm: String = node.name.to_lower()
	for kw in ["door", "anchor", "flame", "fire", "smoke", "ember", "spark", "glow", "halo", "npc", "collider", "blocker", "camera"]:
		if nm.contains(kw):
			return true
	return false


static func _material_signature(mat: Material) -> String:
	if mat == null:
		return "null"
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		if sm.normal_enabled or sm.roughness_texture != null or sm.metallic_texture != null or sm.emission_texture != null or sm.uv1_triplanar:
			return "id:%d" % sm.get_instance_id()
		var tex_id: int = sm.albedo_texture.get_instance_id() if sm.albedo_texture != null else 0
		return "std:%d|%s|%.2f|%.2f|%.2f|%d|%s|%.2f|%d|%d|%s" % [
			tex_id,
			sm.albedo_color.to_html(true),
			sm.roughness,
			sm.metallic,
			sm.metallic_specular,
			1 if sm.emission_enabled else 0,
			sm.emission.to_html(false) if sm.emission_enabled else "",
			sm.emission_energy_multiplier if sm.emission_enabled else 0.0,
			int(sm.cull_mode),
			int(sm.shading_mode),
			"%.2f,%.2f,%.2f,%.2f" % [sm.uv1_scale.x, sm.uv1_scale.y, sm.uv1_offset.x, sm.uv1_offset.y],
		]
	return "id:%d" % mat.get_instance_id()


static func _get_effective_material(mi: MeshInstance3D) -> Material:
	if mi.material_override != null:
		return mi.material_override
	if mi.mesh != null and mi.mesh.get_surface_count() > 0:
		var s_mat := mi.get_surface_override_material(0)
		if s_mat != null:
			return s_mat
		return mi.mesh.surface_get_material(0)
	return null


static func _is_mergeable_mesh(mi: MeshInstance3D, root_inv: Transform3D) -> bool:
	if not mi.visible or mi.mesh == null or mi.get_child_count() > 0:
		return false
	# Only merge PrimitiveMesh (BoxMesh, CylinderMesh, SphereMesh, PrismMesh) so custom
	# hand-built ArrayMeshes (non-indexed domes/gables) never mix index formats in SurfaceTool.
	if not (mi.mesh is PrimitiveMesh):
		return false
	if mi.mesh.get_surface_count() != 1:
		return false
	if mi.mesh is QuadMesh:
		return false
	var mat := _get_effective_material(mi)
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
		if bm.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
			return false
	elif mat is ShaderMaterial:
		return false
	var rel_xf: Transform3D = root_inv * mi.global_transform
	if rel_xf.basis.determinant() <= 0.0001:
		return false
	return true

