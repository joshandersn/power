@tool
extends EditorScenePostImport

# By the time this runs, glTF nodes are already MeshInstance3D. The grass
# cards are the 4-vertex surfaces; everything else keeps its imported material.

func _post_import(scene: Node) -> Object:
	_apply(scene)
	return scene

func _apply(node: Node) -> void:
	if node is MeshInstance3D:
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
