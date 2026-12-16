extends Node

## Generic object pool keyed by PackedScene resource path.

var _pools: Dictionary = {}
var _scene_cache: Dictionary = {}


func acquire(scene_path: String, parent: Node) -> Node:
	var pool: Array = _pools.get(scene_path, [])
	var node: Node = null

	while not pool.is_empty():
		var candidate: Variant = pool.pop_back()
		if is_instance_valid(candidate):
			node = candidate as Node
			break

	if node == null:
		var packed := _get_scene(scene_path)
		if packed == null:
			push_error("PoolManager: Failed to load scene '%s'" % scene_path)
			return null
		node = packed.instantiate()
		node.set_meta(&"pool_scene_path", scene_path)

	if node.get_parent() != parent:
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		parent.add_child(node)

	node.set_meta(&"pool_released", false)
	node.process_mode = Node.PROCESS_MODE_INHERIT
	if node is CanvasItem:
		(node as CanvasItem).visible = true
	elif node is Node3D:
		(node as Node3D).visible = true
	if node.has_method(&"on_pool_acquire"):
		node.call(&"on_pool_acquire")
	return node


func release(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node.get_meta(&"pool_released", false):
		return

	node.set_meta(&"pool_released", true)
	if node.has_method(&"on_pool_release"):
		node.call(&"on_pool_release")

	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	elif node is Node3D:
		(node as Node3D).visible = false

	var scene_path: String = node.get_meta(&"pool_scene_path", "")
	if scene_path.is_empty():
		node.queue_free()
		return

	if not _pools.has(scene_path):
		_pools[scene_path] = []
	(_pools[scene_path] as Array).append(node)


func clear_all() -> void:
	for scene_path in _pools.keys():
		var pool: Array = _pools[scene_path]
		for node in pool:
			if is_instance_valid(node):
				node.queue_free()
	_pools.clear()


func _get_scene(scene_path: String) -> PackedScene:
	if _scene_cache.has(scene_path):
		return _scene_cache[scene_path] as PackedScene
	var packed := load(scene_path) as PackedScene
	if packed != null:
		_scene_cache[scene_path] = packed
	return packed
