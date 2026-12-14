extends SceneTree

const Geometry := preload("res://scripts/frame_geometry.gd")
const DIRECTIONS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const PREVIEW := ["idle", "grass_pull", "studying", "canon_leisure", "eating", "gathering", "context_sleeping", "celebrating"]
const BEHAVIORS := {
	"context_sleeping":"sleeping", "codex_idle":"idle", "codex_surprised":"surprised",
	"codex_disappointed":"disappointed", "garden_look_local":"gathering", "shade_seat_local":"resting",
	"ramen_dining":"eating", "canon_leisure":"resting", "canon_friend":"idle", "canon_share":"receive_reward",
}
const ONCE := ["waking_up","codex_surprised","codex_disappointed","grass_pull_hard","surprised","celebrating","receive_reward"]
# Distinguish adjacent materials that silhouette ink cannot separate.
const TRIM := {
	"hachiware": [Color("#78b0cc"), Color("#fffefe")],
	"kurimanju": [Color("#986c53"), Color("#f9e8c4")],
	"shisa": [Color("#ed9b6f"), Color("#ffedbd")],
	"momonga": [Color("#caeafa"), Color("#ffffff")],
	"rakko": [Color("#fffaf7"), Color("#f9e8c4")],
	"kani": [Color("#efa69b"), Color("#ffbbba")],
}
# Durations are original to V2. A bite is a brief contact followed by a longer pause.
const HOLD_MS := {
	"kani": {"kani_v1_offer":[225,225,225,225,225,225,225,225]},
	"kurimanju": {
		"eating":[350,180,145,210,240,190,260,370],
		"kurimanju_v1_shell":[380,230,160,290,260,230,195,420],
		"kurimanju_v1_snack":[200,140,170,250,260,200,190,270],
	},
	"chiikawa": {
		"eating":[260,220,130,180,270,340,300,300],
		"grass_pull":[290,180,110,230,265,175,100,250],
		"resting":[490,240,180,230,510,180,210,360],
		"ramen_dining":[360,180,160,150,245,210,140,355],
	},
	"hachiware": {
		"eating":[285,160,130,135,180,270,240,200],
		"grass_pull":[190,135,175,190,110,105,340,205],
		"resting":[380,210,180,360,215,175,160,420],
		"ramen_dining":[250,150,115,180,120,220,275,280],
	},
	"usagi": {
		"eating":[140,105,140,130,90,260,165,270],
		"grass_pull":[105,140,110,130,100,120,105,190],
		"resting":[480,280,170,195,310,360,180,325],
		"ramen_dining":[175,115,140,95,105,125,180,205],
	},
}
var raw: String
var size: int
var preview := Image.create(128 * PREVIEW.size(), 384, false, Image.FORMAT_RGBA8)
var bad := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "personal":
		_pack_personal(args[1], args[2])
		return
	if args.size() == 4 and args[0] == "rooms":
		_pack_room_poses(args[1], args[2], args[3])
		return
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var additional := OS.get_cmdline_user_args().has("additional")
	if additional:
		content.residents = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json")).residents
		preview = Image.create(128 * PREVIEW.size(),128 * content.residents.size(),false,Image.FORMAT_RGBA8)
	for i in content.residents.size():
		var resident: Dictionary = content.residents[i]
		raw = OS.get_cmdline_user_args()[0].path_join(resident.id)
		size = _render_size(resident.id)
		var folder := "res://assets/candidates/%s_toon_v2" % resident.id
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for direction in DIRECTIONS:
			for action in ["idle", "walk"]:
				var name: String = action + "_" + direction
				frames.add_animation(name)
				frames.set_animation_speed(name, 10)
				for frame in (8 if action == "walk" else 4):
					var pose := compose(name, frame)
					frames.add_frame(name, ImageTexture.create_from_image(pose), [13.0,10.0,1.0,9.0][frame] if action=="idle" else 1.0)
					if name == "idle_S" and frame == 0:
						preview.blit_rect(pose, Rect2i(0,0,128,128), Vector2i(0,i*128))
		var stride := FileAccess.get_file_as_string(raw.path_join("walk_span.txt")).to_float() * size * Geometry.fit_scale(frames)
		if stride <= 0.0 or not is_finite(stride):
			push_error("Missing stride for " + resident.id)
			quit(1)
			return
		for direction in DIRECTIONS:
			var walk := "walk_" + String(direction)
			frames.set_animation_speed(walk, frames.get_frame_count(walk) * float(resident.speed) / stride)
		if bad:
			quit(1)
			return
		if ResourceSaver.save(frames, folder + "/walk.res", ResourceSaver.FLAG_COMPRESS) != OK:
			bad = true
		var selected: Array = content.action_clip_ids + resident.get("action_clip_ids", [])
		if additional:
			selected = resident.action_clip_ids + content.action_clip_ids
		var paths := []
		for id: String in selected:
			var path := id + "/action.json"
			paths.append(path)
			var directions := ["E","W"] if id == "hunting" else ["S"]
			var behavior: String = BEHAVIORS.get(id, id)
			if id == "kani_v1_offer":
				behavior = "studying"
			elif id == "kurimanju_v1_shell":
				behavior = "eating"
			elif additional and id in resident.action_clip_ids:
				var original := "res://assets/candidates/%s_action_clips/%s/action.json" % [resident.id,id]
				behavior = JSON.parse_string(FileAccess.get_file_as_string(original)).behavior
			var once := id == "kani_v1_offer" or id in ONCE or "_unique_" in id
			var dest := folder.path_join(id)
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
			var sheet := Image.create(128*8, 128*directions.size(), false, Image.FORMAT_RGBA8)
			for row in directions.size():
				for frame in 8:
					var pose := compose(id+"_"+directions[row], frame)
					sheet.blit_rect(pose, Rect2i(0,0,128,128), Vector2i(frame,row)*128)
					if additional and id.ends_with("signature_reaction") and frame==3:
						preview.blit_rect(pose, Rect2i(0,0,128,128), Vector2i(384,i*128))
					if PREVIEW.has(id) and frame==3:
						preview.blit_rect(pose, Rect2i(0,0,128,128), Vector2i(PREVIEW.find(id),i)*128)
			if bad:
				quit(1)
				return
			var png := dest + "/sheet.png"
			if sheet.save_png(png) != OK:
				bad = true
			var fps := 6
			if id in ["context_sleeping","resting","shade_seat_local","codex_idle","waiting","canon_friend","canon_share"]:
				fps = 3
			elif id == "waking_up":
				fps = 4
			elif once:
				fps = 8
			elif id in ["grass_pull","gathering","sticker_work","eating","ramen_dining"]:
				fps = {"chiikawa":4,"hachiware":5,"usagi":7,"kurimanju":4,"momonga":7}.get(resident.id,5)
			var data := {"version":1,"action_id":id,"animation_id":id,"character_id":resident.id,
				"behavior":behavior,"directions":directions,"frames_per_direction":8,
				"fps":fps,"frame_size":128,"foot_pivot":[64,114],"loop_policy":"once" if once else "loop",
				"canon_status":"invented","distribution_allowed":false,"sheet_path":"sheet.png",
				"sheet_sha256":FileAccess.get_sha256(png)}
			var holds: Dictionary = HOLD_MS.get(resident.id, {})
			var timing_id := "resting" if id=="shade_seat_local" else id
			if holds.has(timing_id):
				data["frame_durations_ms"] = holds[timing_id]
			if id == "rakko_dir05_grass_pull":
				data["frame_durations_ms"] = [720,180,150,1350,130,120,120,180]
			write_json(folder.path_join(path),data)
		write_json(folder+"/index.json",{"character_id":resident.id,"version":1,"clips":paths})
		print(resident.id," clips ",paths.size())
	if preview.save_png("res://../art/characters/turns/additional.png" if additional else "res://../art/characters/turns/toon.png") != OK:
		bad = true
	quit(1 if bad else 0)


func write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_line(JSON.stringify(data, "\t"))


func _render_size(id: String) -> int:
	return {"chiikawa":124, "hachiware":124, "usagi":137, "momonga":130}.get(id, 138)


# Personal clips use the same camera scale and anchor as the village.
func _pack_personal(input: String, output: String) -> void:
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	const CELL := 256
	var count := 0
	for id in DirAccess.get_directories_at(input):
		raw = input.path_join(id)
		if not FileAccess.file_exists(raw.path_join("personal_S_0.png")):
			continue
		size = _render_size(id) * 2
		var clips := {"personal_S": id}
		if id == "usagi":
			clips.dance_S = "usagi_dance"
		for clip: String in clips:
			var sheet := Image.create(CELL * 12, CELL, false, Image.FORMAT_RGBA8)
			for frame in 12:
				var pose := compose(clip, frame, 2)
				sheet.blit_rect(pose, Rect2i(0, 0, CELL, CELL), Vector2i(frame * CELL, 0))
			if sheet.save_png(output.path_join(clips[clip] + ".png")) != OK:
				bad = true
			count += 1
	print("V2 personal motion sheets: ", count)
	quit(1 if bad or count == 0 else 0)


# Run with -- rooms <Blender output> <staging directory> <resident id>.
# The village and the detail sheets keep the same pivot and relative ink width.
func _pack_room_poses(input: String, output: String, id: String) -> void:
	raw = input.path_join(id)
	var target := output.path_join(id)
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raw.path_join("poses.json")))
	if clips.is_empty() or DirAccess.make_dir_recursive_absolute(target) != OK:
		quit(1)
		return
	const SCALE := 4
	const CELL := 128 * SCALE
	size = _render_size(id) * SCALE
	for action: String in clips:
		var count: int = clips[action]
		var sheet := Image.create(CELL * count, CELL, false, Image.FORMAT_RGBA8)
		for frame in count:
			var pose := compose(action, frame, SCALE)
			sheet.blit_rect(pose, Rect2i(Vector2i.ZERO, pose.get_size()), Vector2i(CELL * frame, 0))
		var animation := action if action.begins_with("idle_") else "clip_" + action
		if sheet.save_png(target.path_join(animation + ".png")) != OK:
			bad = true
		print(id, " ", animation, " ", count)
	quit(1 if bad else 0)


func compose(name: String, frame: int, scale := 1) -> Image:
	var path := raw.path_join("%s_%d.png" % [name,frame])
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	# Stroke at render resolution so the downsample also smooths the silhouette.
	var ink := Color("#432b2a")
	# The larger framing for Momonga includes the raised tail. Its 608 px
	# walk uses a 6 px pen, so 768 px room renders need 7.58 px, not 9.
	var grid := 304.0 if raw.get_file() == "momonga" else 256.0
	var pitch := maxf(1.0, image.get_width() / grid)
	var unit := floori(pitch)
	var diagonal := roundi(2.0 * pitch)
	var width := floori(3.0 * pitch)
	var fringe := Color(ink, 3.0 * pitch - width)
	var canvas := 128 * scale
	var pivot := Vector2i(Geometry.FOOT_PIVOT) * scale
	var offsets := [Vector2i(width, 0), Vector2i(-width, 0), Vector2i(0, width), Vector2i(0, -width)]
	var trim: Array = TRIM.get(raw.get_file(), [])
	var tail_only := raw.get_file() == "momonga"
	# The upright fan already has a full ring of short fur strokes.
	if tail_only and name in ["idle_N", "idle_NE", "idle_NW", "walk_N", "walk_NE", "walk_NW"]:
		trim = []
	var lines := Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	var contour := Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
	var edge: Image
	if fringe.a > 0.0:
		edge = Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	var source := image.get_used_rect()
	if not source.has_area() or not Rect2i(Vector2i.ZERO,image.get_size()).grow(-ceili(3.0 * pitch)).encloses(source):
		push_error("Incomplete render "+path)
		bad = true
		return Image.create(canvas,canvas,false,Image.FORMAT_RGBA8)
	var trim_pixels := 0
	for y in range(source.position.y,source.end.y):
		for x in range(source.position.x,source.end.x):
			var pixel := image.get_pixel(x,y)
			# The rim of a paw already has ink. Grow the outer contour from its fill only.
			if pixel.r < .36 and pixel.g < .25 and pixel.b < .25:
				continue
			if pixel.a >= 0.5:
				contour.fill_rect(Rect2i(x-width,y-unit,width*2+1,unit*2+1),ink)
				contour.fill_rect(Rect2i(x-unit,y-width,unit*2+1,width*2+1),ink)
				contour.fill_rect(Rect2i(x-diagonal,y-diagonal,diagonal*2+1,diagonal*2+1),ink)
				if edge != null:
					edge.fill_rect(Rect2i(x-width-1,y-unit,width*2+3,unit*2+1),fringe)
					edge.fill_rect(Rect2i(x-unit,y-width-1,unit*2+1,width*2+3),fringe)
				if not trim.is_empty() and matches_paint(pixel, trim[0]):
					trim_pixels += 1
					for offset: Vector2i in offsets:
						var point: Vector2i = Vector2i(x,y) + offset
						if source.has_point(point) and matches_paint(image.get_pixelv(point), trim[1]):
							# One antialiased nose pixel can match the tail colour.
							# Only ink a boundary with solid blue behind it.
							if tail_only and not matches_paint(image.get_pixelv(Vector2i(x,y) - offset), trim[0]):
								continue
							lines.set_pixel(x,y,ink)
							break
	if raw.get_file() == "hachiware" and trim_pixels < source.get_area() * 0.02:
		push_error("Missing blue markings in " + path)
		bad = true
	image.blend_rect(lines,source,source.position)
	contour.blend_rect(image,source,source.position)
	if edge != null:
		edge.blend_rect(contour,Rect2i(Vector2i.ZERO,contour.get_size()),Vector2i.ZERO)
		contour = edge
	image = contour
	image.fix_alpha_edges()
	image.resize(size,size,Image.INTERPOLATE_LANCZOS)
	var pose := Image.create(canvas,canvas,false,Image.FORMAT_RGBA8)
	var rect := image.get_used_rect()
	var base := pivot - Vector2i(size/2,rect.end.y)
	# Only airborne actions keep a vertical displacement. Both dance accents are grounded.
	if "unique_" in name or "surprised" in name or "celebrating" in name or "receive_reward" in name:
		var standing := Image.load_from_file(raw.path_join("idle_S_0.png"))
		standing.resize(size,size,Image.INTERPOLATE_LANCZOS)
		var jump := maxi(0,standing.get_used_rect().end.y+1-rect.end.y)
		base.y -= mini(jump, maxi(0, rect.position.y + base.y - 2))
	if rect.size.x > 110 * scale and ("sleeping" in name or "waking" in name):
		base.x = pivot.x-rect.get_center().x
	if (rect.position + base).x < 2 or (rect.position + base).y < 2 or (rect.end + base).x > canvas - 2:
		push_error("Clipped "+path+" "+str(rect)+" "+str(base))
		bad = true
	pose.blend_rect(image,rect,base+rect.position)
	if name.begins_with("walk_") or name.begins_with("idle_"):
		var bounds := pose.get_used_rect()
		var aligned := Image.create(canvas,canvas,false,Image.FORMAT_RGBA8)
		aligned.blit_rect(pose,bounds,bounds.position + Vector2i(0, pivot.y-bounds.end.y))
		pose = aligned
	pose.fix_alpha_edges()
	return pose


func matches_paint(pixel: Color, paint: Color) -> bool:
	return pixel.a > 0.96 and absf(pixel.r-paint.r) < 0.024 and absf(pixel.g-paint.g) < 0.024 and absf(pixel.b-paint.b) < 0.024
