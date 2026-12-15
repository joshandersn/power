@tool
extends EditorScenePostImport

# Grass cards are the 4-vertex surfaces. Godot 4.8 hands this script MeshInstance3D
# nodes; older imports used ImporterMeshInstance3D. Handle both.

func _post_import(scene: Node) -> Object:
	_apply(scene)
	return scene

func _apply(node: Node) -> void:
	if node is ImporterMeshInstance3D:
		var importer_mesh: ImporterMesh = node.mesh
		if importer_mesh:
			for surface in importer_mesh.get_surface_count():
				var verts: PackedVector3Array = importer_mesh.get_surface_arrays(surface)[Mesh.ARRAY_VERTEX]
				if verts.size() == 4:
					importer_mesh.set_surface_material(surface, load("res://Materials/grass_tuft.tres"))
					if "cast_shadow" in node:
						node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mesh := mesh_instance.mesh
		if mesh:
			for surface in mesh.get_surface_count():
				var verts: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				if verts.size() == 4:
					mesh_instance.set_surface_override_material(surface, load("res://Materials/grass_tuft.tres"))
					mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply(child)
