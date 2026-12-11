@tool
extends EditorScenePostImport

const PSX_SHADER_PATH := "res://shaders/psx_surface.gdshader"


func _post_import(scene: Object) -> Object:
	var root := scene as Node
	if root == null:
		return scene
	_strip_blender_preview_lights(root)
	var shader := load(PSX_SHADER_PATH) as Shader
	if shader != null:
		PsxMaterialApplier.apply_recursive(root, shader)
	return scene


func _strip_blender_preview_lights(node: Node) -> void:
	for ch in node.get_children():
		if ch.name.begins_with("HLight_") or (ch is Light3D and ch.name.begins_with("Preview")):
			node.remove_child(ch)
			ch.free()
		else:
			_strip_blender_preview_lights(ch)
