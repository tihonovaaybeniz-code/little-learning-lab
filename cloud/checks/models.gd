extends SceneTree

func _init():
	var parts := PackedStringArray()
	for id in ["courier","rabbit","bird","deer","frog","mouse","fox","robot","sunda","lunna"]:
		var packed=load("res://assets/models/"+id+".glb")
		var m=packed.instantiate()
		var meshes=m.find_children("*","MeshInstance3D",true,false)
		var faces=0
		for child in meshes:
			var arrays=child.mesh.surface_get_arrays(0)
			if arrays[Mesh.ARRAY_COLOR]==null:
				push_error("missing vertex color")
				quit(3)
				return
			faces+=arrays[Mesh.ARRAY_INDEX].size()/3
			if id=="courier": parts.append(child.get_parent().name)
		print(id, " meshes=",meshes.size()," tris=",faces, " eyes=",m.find_child("Eyes",true,false).position," head=",m.find_child("Head",true,false).position)
		if id=="courier":
			var mat=meshes[0].get_active_material(0)
			print(mat.vertex_color_use_as_albedo,mat.vertex_color_is_srgb,meshes[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0])
		m.free()
	print(parts)
	quit()
