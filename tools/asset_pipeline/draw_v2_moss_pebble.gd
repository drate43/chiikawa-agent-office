extends SceneTree
## Local V2 encounter, redrawn from the project's existing moss pebble.
## godot --headless --path godot --script ../tools/asset_pipeline/draw_v2_moss_pebble.gd -- /absolute/output

const INPUT := "res://assets/candidates/moss_pebble_encounter/sprite.png"
const TARGET := "res://assets/candidates/moss_pebble_v2/sheet.png"
const CELL := Vector2i(160, 150)
const FRAMES := 8


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	var sheet := Image.create(CELL.x * FRAMES, CELL.y, false, Image.FORMAT_RGBA8)
	var seen := {}
	for i in FRAMES:
		var pose := Image.new()
		if pose.load_svg_from_string(_frame(i), 3.0) != OK:
			quit(1)
			return
		pose.fix_alpha_edges()
		pose.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		var bounds := pose.get_used_rect()
		if not Rect2i(Vector2i.ZERO, CELL).grow(-2).encloses(bounds) or bounds.end.y < 143:
			push_error("Clipped or hovering frame %d %s" % [i, bounds])
			quit(1)
			return
		seen[hash(pose.get_data())] = true
		sheet.blit_rect(pose, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
	var png := out.path_join("sheet.png")
	if seen.size() != FRAMES or sheet.save_png(png) != OK:
		quit(1)
		return
	var source := {"status":"local_candidate", "distribution_allowed":false,
		"scope":"마을에서 만든 이끼바위의 등과 네 발, 고사리 잎을 다시 그렸습니다. 기존 후보의 최초 제작자와 권리는 확인되지 않았습니다.",
		"source":"tools/asset_pipeline/draw_v2_moss_pebble.gd",
		"input":{"path":INPUT, "sha256":FileAccess.get_sha256(INPUT)},
		"sprites":[{"path":TARGET, "sha256":FileAccess.get_sha256(png), "frames":FRAMES}]}
	var file := FileAccess.open(out.path_join("SOURCE.json"), FileAccess.WRITE)
	file.store_line(JSON.stringify(source, "  "))
	print("Moss pebble: ", seen.size(), " distinct poses")
	quit()


func _frame(i: int) -> String:
	var step := TAU * i / FRAMES
	var rise := -2.0 * absf(sin(step))
	var art := '<svg xmlns="http://www.w3.org/2000/svg" width="160" height="150" stroke="#65483c" stroke-width="3.1" stroke-linejoin="round" stroke-linecap="round"><g transform="translate(4 6) scale(.95)">'
	art += '<ellipse cx="81" cy="140" rx="66" ry="6" fill="#836240" opacity=".19" stroke="none"/>'
	for leg in 4:
		var beat := step + (PI if leg in [0,3] else 0.0)
		var back := leg in [0,2]
		var x: float = [22,54,106,133][leg] + 4.0 * cos(beat)
		var y := (126 if back else 132) - 5.0 * maxf(0, sin(beat))
		art += '<g transform="translate(%.2f %.2f)"><path d="M-8 -13Q-16 6 -8 11Q0 15 8 10L10 -15Z" fill="%s"/><path d="M-7 6l1 -2m5 3 1 -2" stroke-width="1.8"/></g>' % [x,y,"#b39578" if back else "#ddbc91"]
	art += '<g transform="translate(0 %.2f)">' % rise
	# A lagging fern tip and small stone chips follow the rock's weight shift.
	art += '<g transform="rotate(%.2f 84 51)">' % (6.0 * sin(step - .65))
	art += '<path d="M82 51Q79 26 102 18" stroke-width="7" fill="none"/><path d="M82 51Q79 26 102 18" stroke-width="3" stroke="#c6df87" fill="none"/>'
	art += '<path fill="#add381" d="M88 29Q79 19 84 13Q89 10 94 18Q93 7 99 7Q105 6 106 15Q108 8 116 8Q134 10 138 24Q128 17 121 21Q125 26 121 30Q116 34 109 27Q110 39 100 34L96 29L90 35Z"/>'
	art += '<path d="M91 28Q111 12 130 19" stroke-width="2" fill="none"/></g>'
	art += '<path d="M10 89Q16 63 38 57L61 43Q86 34 108 51Q129 58 137 80Q153 95 149 117Q146 131 121 133Q69 141 27 127Q2 121 10 89Z" fill="#d2bca1"/>'
	art += '<path d="M13 104Q24 127 70 121Q114 122 132 102L144 96Q157 124 126 130Q74 141 28 124Q13 119 13 104" stroke="none" fill="#ba9d88"/>'
	art += '<path d="M94 97l14 -7 11 4 6 9 -15 5 -13 -3Z" stroke="none" fill="#ead7b7"/><path d="M92 119l10 -3m29 -6 5 -6M31 68l10 -5" stroke="#997a64" stroke-width="2.3" fill="none"/>'
	art += '<path fill="#9dc175" d="M16 75Q14 63 31 61Q30 49 46 51Q57 35 77 42Q90 34 100 45Q113 43 119 56Q137 54 138 75Q149 76 145 87Q137 96 129 83Q119 98 108 82Q101 93 93 78Q84 80 78 70Q75 85 62 81Q55 76 57 70Q43 78 39 69Q31 81 16 75Z"/>'
	art += '<path d="M33 59Q41 53 49 58Q56 42 75 49Q84 41 93 50M102 57Q109 53 114 63" stroke="#d7e997" stroke-width="5" fill="none"/>'
	art += '<path d="M55 52l-2 5m8 -3 -1 4m42 11 1 -4m4 7 2 -4M124 76l1 -5" stroke="#6e914d" stroke-width="2.1"/>'
	art += '<path d="M114 66Q115 51 125 57Q130 60 122 67Q133 66 132 72Q128 79 116 72Z" fill="#d9e296" stroke-width="2.1"/>'
	art += '<path d="M17 86l9 3M52 89l11 -5" fill="none"/>'
	if i == 6:
		art += '<path d="M19 97q4 -2 7 0M54 97q5 -3 9 0" fill="none"/>'
	else:
		art += '<g fill="#483236" stroke="none"><ellipse cx="23" cy="96" rx="3.8" ry="5.4"/><ellipse cx="58" cy="95" rx="4.5" ry="5.6"/></g>'
		art += '<path d="M22 94h.3m34.8 -1h.3" stroke="white" stroke-width="2.4"/>'
	art += '<path d="M34 106q4 -4 8 0" fill="none" stroke-width="2.5"/><path d="M17 106l4 1m39 -2 9 -1" stroke="#df9f87" stroke-width="4"/>'
	return art + '</g></g></svg>'
