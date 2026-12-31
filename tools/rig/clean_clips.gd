extends SceneTree
## Cleans the arm roll in every packed clip once: godot --headless --path . -s tools/rig/clean_clips.gd -- <folder with the original .res files>
func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	for g: String in DirAccess.get_files_at(src):
		var p: MotionPack = ResourceLoader.load(src + "/" + g, "", ResourceLoader.CACHE_MODE_IGNORE); var worst := 0.0; var after := 0.0
		for c: MotionClip in p.clips:
			for k in 2:
				for f in range(1, c.frames()):
					for b in [7, 8, 9, 11, 12, 13]:
						var a := rad_to_deg(c.q(f - 1, b).angle_to(c.q(f, b)))
						if k == 0: worst = maxf(worst, a)
						else:
							after = maxf(after, a)
							if a > 75.0 and b != 9 and b != 13: print('   ', c.id, ' frame ', f, ' bone ', Humanoid.BONES[b], ' %.0f' % a)
				if k == 0: ArmFix.clean(c)
		print(g, " biggest arm turn in one frame: %.0f -> %.0f degrees" % [worst, after]); ResourceSaver.save(p, "res://assets/animations/" + g, ResourceSaver.FLAG_COMPRESS)
	quit()
