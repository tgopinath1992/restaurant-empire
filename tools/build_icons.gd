extends Control
## Takes the pictures for the cards from the game's own 3D models. Needs a window:
## godot --path . res://tools/build_icons.tscn
const LIST := preload("res://tools/icon_list.gd").LIST

func _ready() -> void:
	var s := BTStage3D.new()
	s.font = ThemeDB.fallback_font
	s.size = Vector2(512, 512)
	add_child(s)
	s.models("res://assets/models.bin")
	s.set_process(false)
	s._dome.visible = false
	s.view.transparent_bg = true
	s.env.background_mode = Environment.BG_CLEAR_COLOR
	s.sun.shadow_enabled = false
	s.view.size = Vector2i(512, 512)
	s.light(Vector3(-46, 22, 0), Color("fff4dc"), 0.82, Color("cfe0f4"), 0.5)
	s.cam.fov = 20.0
	for file: String in LIST:
		var box := AABB()
		for m in LIST[file]:
			var t := Transform3D(Basis(Vector3.UP, deg_to_rad(m[2])).scaled(Vector3.ONE * m[3]), m[1])
			s.put_t(m[0], t, Color(1.0, 0.5, 0.06, 0), Color(m[4]) if m.size() > 4 else Color.WHITE)
			var b: AABB = t * (s._models[m[0]] as Mesh).get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		BTStage3D._flush(s._crowd)
		var c := box.get_center()
		s.cam.look_at_from_position(c + Vector3(0, 0.42, 1).normalized() * box.size.length() * 2.9, c)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im := s.view.get_texture().get_image()
		im = im.get_region(im.get_used_rect())
		var n := maxi(im.get_width(), im.get_height())
		var sq := Image.create_empty(n + 8, n + 8, false, im.get_format())
		sq.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((n + 8 - im.get_width()) / 2, (n + 8 - im.get_height()) / 2))
		sq.resize(224, 224, Image.INTERPOLATE_LANCZOS)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/" + file).get_base_dir())
		sq.save_webp(ProjectSettings.globalize_path("res://assets/%s.webp" % file), true, 0.9)
	get_tree().quit()
