class_name MeshBatcher
extends RefCounted


static func merge(root: Node3D) -> void:
	var builders: Dictionary[Array, SurfaceTool] = {}
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if node.material_override == null or node.is_queued_for_deletion():
			continue
		var key := [node.material_override, node.cast_shadow]
		if not builders.has(key):
			builders[key] = SurfaceTool.new()
		builders[key].append_from(node.mesh, 0, _relative_transform(node, root))
		node.mesh = null
	for key in builders:
		var merged := MeshFactory.instance(builders[key].commit(), key[0])
		merged.cast_shadow = key[1]
		root.add_child(merged)
	_remove_empty(root)


static func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent() as Node3D
	while parent and parent != root:
		result = parent.transform * result
		parent = parent.get_parent() as Node3D
	return result


static func _remove_empty(root: Node3D) -> void:
	for child in root.get_children():
		if child.scene_file_path != "":
			continue
		if child is Node3D:
			_remove_empty(child)
		var is_plain := child.get_class() == "Node3D"
		var is_blank: bool = child is MeshInstance3D and child.mesh == null
		if child.get_child_count() == 0 and (is_plain or is_blank):
			root.remove_child(child)
			child.queue_free()
