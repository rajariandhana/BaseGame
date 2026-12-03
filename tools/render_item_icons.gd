extends Node
# Editor tool: renders every ItemData's scene into items/<folder>/<id>_icon.png
# (transparent background, same three-quarter view for all), used as the item's
# inventory icon. Run this scene (F6) after adding or changing an item, then set
# the new PNG as the ItemData's `icon`. Existing icons are overwritten.
const SIZE := 256
func _ready() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 0.74)
	env.ambient_light_energy = 0.7
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-50, 35, 0)
	viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	camera.current = true
	var dir := DirAccess.open("res://items")
	for folder in dir.get_directories():
		for file in DirAccess.get_files_at("res://items/" + folder):
			if not file.ends_with(".tres"):
				continue
			var path := "res://items/%s/%s" % [folder, file]
			var data = load(path)
			if not data is ItemData or data.scene == null:
				continue
			var item: Node3D = data.scene.instantiate()
			if item is RigidBody3D:
				item.freeze = true
			viewport.add_child(item)
			await get_tree().process_frame
			# frame the item's meshes
			var box := AABB()
			var first := true
			for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
				if not mesh.visible or mesh.mesh == null:
					continue
				var b: AABB = mesh.global_transform * mesh.get_aabb()
				box = b if first else box.merge(b)
				first = false
			var centre := box.get_center()
			var radius := box.size.length() / 2.0
			var view := Vector3(0.9, 0.75, 1.2).normalized()
			camera.size = radius * 1.95
			camera.look_at_from_position(centre + view * (radius * 4.0 + 1.0), centre)
			camera.near = 0.01
			camera.far = radius * 10.0 + 5.0
			# the viewport's texture lags the camera by a frame or two
			for i in 4:
				await RenderingServer.frame_post_draw
			var out := "res://items/%s/%s_icon.png" % [folder, data.id]
			viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
			print("ICON ", out)
			item.queue_free()
			await get_tree().process_frame
	get_tree().quit()
