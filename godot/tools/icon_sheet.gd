extends SceneTree
## Contact sheet of every icon at 48, 24 and 11 px radius, for reviews.
##   xvfb-run godot --path godot --resolution 1400x720 -s tools/icon_sheet.gd -- out.png


class Sheet extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(4000, 4000)), Color("1b2341"))
		var i := 0
		for name in IconArt.NAMES:
			var at := Vector2(60 + (i % 7) * 198, 70 + (i / 7) * 160)
			IconArt.draw(self, name, at, 48.0)
			IconArt.draw(self, name, at + Vector2(82, -18), 24.0)
			IconArt.draw(self, name, at + Vector2(82, 28), 11.0)
			i += 1


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sheet := Sheet.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(sheet)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
