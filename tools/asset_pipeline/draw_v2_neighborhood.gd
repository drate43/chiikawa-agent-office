extends SceneTree
## Run with godot --headless --path godot --script ../tools/asset_pipeline/draw_v2_neighborhood.gd -- <candidate root>.
## Original local visitor and counter art. Does not read, modify or package reference stills.
const Mob := preload("res://scripts/idle_game/idle_v2_neighborhood_actor.gd")
const ROLES := ["acorn_post", "shell_tinker", "folded_book", "reed_keeper"]
const FABRICS := ["#a5bbc8", "#b5b4cc", "#acb4d1", "#a1beb9"]
const HOODS := [
	"M-18-41 Q-23-47-18-51 Q-13-55-9-49 Q-1-52 8-49 Q16-57 20-49 Q22-46 18-41",
	"M-17-42 Q-23-57-15-52 L-8-48 Q0-50 8-48 L16-52 Q22-54 17-42",
	"M-15-44 Q-10-48-7-48 Q-10-61-4-60 Q-1-59-1-49 L5-49 Q6-63 11-59 Q14-57 10-47 Q15-45 17-42",
	"M-18-41 Q-22-48-14-50 L-8-49 Q0-52 8-49 Q20-52 18-41",
]
const STAFF_SCALE := 6
const INK := "#523d40"


func _initialize() -> void:
	var destination := OS.get_cmdline_user_args()[0]
	var mob_dir := destination.path_join("v2_neighborhood_mobs/round_v3")
	# Runtime poses come from art/characters/armor_staff/build.py.
	var desk := destination.path_join("v2_labor_desk_flat")
	for folder in [mob_dir, desk, desk.path_join("ramen"), desk.path_join("seated"), desk.path_join("pochette")]:
		if DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(1)
			return
	for role in ROLES.size():
		var cells := ""
		for row in 9:
			for col in 8:
				cells += _neighbor(role, col, row)
		if not _save(mob_dir.path_join(ROLES[role] + ".png"), 704, 792, cells):
			quit(1)
			return
	for action in ["idle", "paper", "point", "ticket", "reward"]:
		if not _save(desk.path_join(action + ".png"), 128, 128, _clerk(action), STAFF_SCALE):
			quit(1)
			return
	for vendor in ["ramen", "seated", "pochette"]:
		for action in ["idle", "welcome", "work"]:
			var path := desk.path_join(vendor).path_join(action + ".png")
			if not _save(path, 128, 104 if vendor == "seated" else 128, _clerk(action, vendor), STAFF_SCALE):
				quit(1)
				return
	quit()


func _save(path: String, width: int, height: int, drawing: String, scale := 1) -> bool:
	var image := Image.new()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke="%s" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" fill="none">%s</svg>' % [width,height,INK,drawing]
	if image.load_svg_from_string(svg, maxf(3.0, scale)) != OK:
		return false
	image.fix_alpha_edges()
	if image.get_width() != width * scale:
		image.resize(width * scale, height * scale, Image.INTERPOLATE_BILINEAR)
		image.fix_alpha_edges()
	return image.save_png(path) == OK


func _neighbor(role: int, col: int, row: int) -> String:
	var far := col in [5,6,7]
	var mirror := -1 if col in [3,4,5] else 1
	var flank := col in [0,4]
	var offset := 17 if flank else 0 if col in [2,6] else 9
	var walk := row in [1,2,3,4]
	var beat := row - 5
	var lift: int = [0,1,2,1][beat] if beat >= 0 else 0
	var fur: String = FABRICS[role]
	var svg := '<g transform="translate(%d %d) scale(%d 1)">' % [col*88+44,row*88+82,mirror]
	svg += '<ellipse cy="1" rx="19" ry="3" fill="#62755b" opacity=".18" stroke="none"/>'
	for side in [-1,1]:
		var foot_x: int = side * (6 if flank else 9)
		var foot_y := -5
		var shoe := fur
		if walk:
			# Project the same left/right step onto each column of the atlas.
			var angle := TAU * col / 8.0
			var half_step := float((Mob.ROAD_ROLES + Mob.WALKS)[role].speed) / Mob.WALK_FPS
			var phase := (row - 1) * PI / 2.0
			foot_x = mirror * side * roundi(8.0 * sin(angle) + half_step * cos(phase) * cos(angle))
			foot_y -= maxi(0, roundi(-3.0 * side * sin(phase)))
			if side * cos(angle) > 0.1:
				shoe = "#" + Color(fur).darkened(0.11).to_html(false)
		svg += '<ellipse cx="%d" cy="%d" rx="4.5" ry="4" fill="%s"/>' % [foot_x,foot_y,shoe]
	var rise := 2 if walk and row in [2,4] else 0
	var sway: int = [0,1,0,-1,0][row] if walk else 0
	var width: float = [1.0,1.06,0.94,1.0][role]
	var turn := 0 if col in [2,6] else 2 if flank else 1
	var shade := "#" + Color(fur).darkened(0.13).to_html(false)
	svg += '<g transform="translate(%d %d) scale(%.2f 1)">' % [sway,-rise,width * (0.87 if flank else 1.0)]
	# The held object recedes behind the shoulder on the two rear diagonals.
	if far and turn != 0:
		svg += _carry(role, turn, beat, lift, sway, true)
	svg += '<path fill="%s" d="M-13-24 C-20-10-13-5 0-5 S20-10 13-24Z"/>' % fur
	svg += '<path fill="%s" stroke="none" d="M-14-19 Q0-12 14-19 L13-23 H-13Z"/>' % shade
	if far:
		svg += _back(role, turn, fur, shade)
	var dip := mini(1, lift) if role in [0,2] else 0
	svg += '<g transform="translate(%d %d)">' % [turn,dip]
	svg += _head(role, turn, far, lift)
	svg += '</g>'
	if not far:
		svg += _carry(role, turn, beat, lift, sway, false)
	return svg + '</g></g>'


func _head(role: int, turn: int, far: bool, lift: int) -> String:
	var fur: String = FABRICS[role]
	var hood: String = HOODS[role]
	if turn == 2 and role == 1:
		hood = "M-18-41 Q-20-55-14-53 L-6-49 Q2-50 9-48 L13-51 Q18-54 16-43"
	elif turn == 2 and role == 2:
		hood = "M-18-41 Q-15-46-11-47 Q-18-62-11-62 Q-7-62-5-50 Q-5-64 1-61 Q5-60 2-49 Q11-49 17-42"
	var svg := '<path fill="%s" d="%s C31-26 17-20 1-20 C-17-20-30-28-18-41Z"/>' % [fur,hood]
	svg += '<path d="M-20-31 Q-18-21 3-21 Q-18-20-20-31" stroke="none" fill="#66547c" opacity=".25"/>'
	if role == 0:
		svg += '<path d="M-20-43 C-21-57 17-62 20-44 Q0-39-20-43Z" fill="#6c99b4"/>'
		svg += '<path d="M-18-46 Q0-43 18-47" stroke="#a3cddd" stroke-width="1.5"/>'
		if far:
			svg += '<rect x="%d" y="-46" width="10" height="4" rx="2" fill="#446c86" stroke-width="1"/>' % [-5-turn*9]
		else:
			svg += '<path d="M%d-42 Q13-42 20-44 L%d-42 Q16-36 %d-42Z" fill="#426982" stroke-width="1.5"/>' % [-17+turn*11,20+turn*4,-17+turn*11]
			svg += '<circle cx="%d" cy="-48" r="3" fill="#ffd88a" stroke-width="1.2"/>' % [turn*7]
	elif role == 3:
		svg += '<path d="M-26-42 Q-26-44-17-45 C-15-60 14-61 16-45 Q29-44 26-42 Q5-35-26-42Z" fill="#f8d38d"/>'
		svg += '<path d="M-16-46 Q0-43 15-46" stroke="#a35b43" stroke-width="3"/><path d="M-22-42 Q0-37 22-42" stroke="#c88f59" stroke-width="1"/>'
		if far:
			svg += '<path transform="translate(%d 0)" d="M0-45 Q-10-51-6-42 L0-44 Q8-38 6-47Z" fill="#cb7f5b" stroke-width="1.2"/>' % [-11*turn]
	elif not far:
		if role == 1:
			svg += '<path d="M-16-46 L-16-49 L-12-46 M12-46 L15-49 L15-46" fill="#e5c4c4" stroke="none"/>'
		elif turn != 2:
			svg += '<path d="M-5-56 L-4-50 M9-56 L8-50" stroke="#e4c7d5" stroke-width="2.3"/>'
	if not far:
		var eyes: Array = [[-8,8],[1,15],[14]][turn]
		for x: int in eyes:
			var y := -33 + mini(1,lift)
			svg += '<g transform="translate(%d %d)" stroke="none"><ellipse rx="1.9" ry="2.3" fill="#48353b"/><circle cx="-.5" cy="-.8" r=".67" fill="#fff4e6"/></g>' % [x,y]
			var cheek := x + (-4 if x == eyes[0] else 3)
			svg += '<ellipse cx="%d" cy="-29" rx="2.4" ry="1.4" fill="#f3bfbe" opacity=".84" stroke="none"/>' % cheek
	return svg


func _back(role: int, turn: int, fur: String, shade: String) -> String:
	var svg := '<path d="M-13-21 Q-21-20-18-13 Q-16-10-13-15" fill="%s"/>' % fur
	if turn == 0:
		svg += '<path d="M14-20 Q21-16 16-12 L14-15" fill="%s"/>' % fur
	svg += '<g transform="translate(%d 0)">' % [-8*turn]
	if role == 0:
		svg += '<path d="M10-23 L-8-10" stroke="#79574a" stroke-width="3.8"/><rect x="-13" y="-18" width="15" height="11" rx="3" fill="#ae7353"/><path d="M-12-16 Q-6-10 1-16" stroke-width="1.4"/><circle cx="-5" cy="-13" r="1.5" fill="#ffd281" stroke="none"/>'
	elif role == 1:
		svg += '<path d="M0-10 Q-9-8-9-14 T-5-17" stroke-width="6"/><path d="M0-10 Q-9-8-9-14 T-5-17" stroke-width="3" stroke="%s"/>' % fur
	else:
		svg += '<ellipse cy="-11" rx="4.7" ry="4" fill="%s" stroke-width="1.5"/>' % shade
		svg += '<ellipse cy="-12" rx="3.7" ry="2.5" fill="%s" stroke="none"/>' % fur
	return svg + '</g>'


func _carry(role: int, turn: int, beat: int, lift: int, sway: int, behind: bool) -> String:
	# Grip points, hands and arm endpoints share the item's rotation and projection.
	var fur: String = FABRICS[role]
	var offset: int = [0,9,20][turn]
	var width: float = [1.0,0.91,0.79][turn]
	var tilt: int = [-4,2,0,16][role] * lift + sway
	var raise_by := lift + (1 if role == 0 and lift == 2 else 0)
	var origin := Vector2(15 if behind else offset, -16 - raise_by)
	if behind:
		width = 0.65
	var svg := ""
	var hands := ""
	var grip: int = [11,11,12,10][role]
	for side in [-1,1]:
		if side == 1 and turn == 2 or behind and side == -1:
			continue
		var shoulder := Vector2(13 if behind else side*14 + turn*5, -18)
		var point := Vector2(side*grip, 1).rotated(deg_to_rad(tilt))
		point.x *= width
		point += origin
		var arm := 'd="M%d %d Q%d -12 %.2f %.2f"' % [shoulder.x,shoulder.y,shoulder.x,point.x,point.y]
		svg += '<path %s stroke-width="8"/><path %s stroke-width="4.8" stroke="%s"/>' % [arm,arm,fur]
		hands += '<ellipse cx="%d" cy="1" rx="4" ry="3.2" fill="%s" stroke-width="1.6"/>' % [side*grip,fur]
	svg += '<g transform="translate(%d %d) scale(%.2f 1) rotate(%d)">' % [origin.x,origin.y,width,tilt]
	svg += _activity(role, beat, lift) + hands + '</g>'
	if role == 3 and beat in [1,2,3]:
		var tip := Vector2(22,-5).rotated(deg_to_rad(tilt))
		var drop := origin + Vector2(tip.x*width,tip.y+2+beat*2)
		svg += '<path transform="translate(%.2f %.2f)" d="M0-3 Q5 3 0 3 Q-5 3 0-3" fill="#70c4e1" stroke="#498ba9" stroke-width="1"/>' % [drop.x,drop.y]
	return svg


func _activity(role: int, beat: int, lift: int) -> String:
	var art := ""
	match role:
		0:
			art = '<rect x="-12" y="-7" width="24" height="14" rx="2" fill="#fff2d9"/><path d="M-10 6 L-4 1 M10 6 L4 1" stroke="#dca77a" stroke-width="1.2"/>'
			art += '<path d="M-11-6 L0 2 L11-6" stroke-width="1.4"/><circle r="2.5" fill="#db6c56" stroke="#a44f4c" stroke-width="1"/>'
		1:
			art = '<path d="M-9 2 C-10-14 10-14 9 2" stroke="#945d40" stroke-width="3"/><circle cx="-5" cy="-3" r="4.6" fill="#ffb551" stroke-width="1.4"/>'
			art += '<g transform="translate(4 %d)"><circle r="4.5" fill="#eb7a61" stroke-width="1.4"/><path d="M0-4 Q0-8 5-7 Q4-4 0-4" fill="#83a852" stroke-width=".9"/></g>' % [-3-mini(lift,1)]
			art += '<path d="M-13-1 H13 L10 7 Q0 10-10 7Z" fill="#e5b372"/><path d="M-9 4 H9 M-5 2 L-4 7 M0 2 V7 M5 2 L4 7" stroke="#a16a45" stroke-width="1.2"/><path d="M-11 0 H11" stroke="#ffda8f"/>'
		2:
			art = '<path d="M-13-6 Q-5-7 0-4 Q5-7 13-6 V7 Q4 6 0 9 Q-4 6-13 7Z" fill="#568892"/>'
			art += '<path d="M-11-7 Q-5-8 0-5 Q5-8 11-7 V5 Q5 4 0 7 Q-5 4-11 5Z" fill="#fff0c7" stroke-width="1.3"/><path d="M0-4 V6 M-9-3 L-3-2 M4-2 L9-3" stroke-width="1.2" stroke="#b88562"/><path d="M6 5 V9" stroke="#db6456"/>'
			if beat in [1,2]:
				art += '<path transform="scale(%d 1)" d="M0-5 Q4-11 7-10 L7 2 Q2 3 0 7Z" fill="#fffaf2" stroke-width="1.1"/>' % [1 if beat==1 else -1]
		3:
			art = '<path d="M-8-2 C-18-9-18 8-8 5 M6-1 L20-7 L21-3 L8 6" fill="#85bcb8"/><path d="M18-8 L22-10 L24-3 L20-2Z" fill="#ebba72" stroke-width="1.5"/>'
			art += '<path d="M-6-4 C-6-12 6-12 6-4" stroke-width="2.6"/><rect x="-9" y="-5" width="18" height="13" rx="3" fill="#71b3b2"/><path d="M-6-3 H6 M-6 5 H6" stroke="#bae0cf" stroke-width="1.5"/>'
	return art


func _clerk(action: String, vendor := "labor") -> String:
	var seated := vendor == "seated"
	var ramen := vendor == "ramen"
	var pochette := seated or vendor == "pochette"
	var metal := "#c6bbae"
	if ramen:
		metal = "#e8da64"
	elif pochette:
		metal = "#d2d0cf"
	var armor := '<g fill="%s" stroke="#492f2b" stroke-width="2.35">' % metal
	if seated:
		armor += '<path d="M51 77 Q14 60 17 84 Q20 104 58 97 L70 97 Q108 104 111 84 Q114 60 77 77Z"/>'
		armor += '<path d="M29 75 Q23 81 28 92 M99 75 Q105 81 100 92 M40 89 Q45 84 64 91 Q86 83 89 91 Q92 97 82 100 H47 Q37 98 40 89Z"/>'
	else:
		armor += '<path d="M45 68 Q38 86 42 96 H45 L46 116 Q35 125 48 125 H59 L62 94 H66 L69 125 H80 Q93 125 82 116 L83 96 H86 Q90 86 83 68Z"/>'
		armor += '<path d="M44 90 Q43 84 53 84 Q64 85 61 95 Q50 100 44 94Z M67 95 Q64 85 75 84 Q85 84 84 94 Q79 100 67 95Z M46 105 Q54 109 60 106 M68 106 Q74 109 82 105 M46 116 Q54 114 59 119 M69 119 Q74 114 82 116"/>'
	armor += '<path d="M40 47 Q42 36 64 36 Q86 36 88 47 L82 68 L84 74 L64 88 L44 74 L46 68Z"/><path d="M45 65 Q52 69 64 64 Q76 69 83 65 M45 71 Q64 74 83 71"/>'
	armor += '<path d="M36 47 Q29 65 40 72 L50 65 L47 43Z M92 47 Q99 65 88 72 L78 65 L81 43Z"/>'
	armor += '<path d="M54 38 Q40 32 34 46 Q32 53 42 51 Q50 50 54 44 M74 38 Q88 32 94 46 Q96 53 86 51 Q78 50 74 44"/><path d="M37 46 Q43 47 48 42 M91 46 Q85 47 80 42" fill="none" stroke-width="1.8"/>'
	armor += '<path d="M46 22 Q46 4 64 4 Q82 4 82 22 Q82 38 68 43 H60 Q46 38 46 22Z"/><path d="M48 18 Q49 14 58 11 L64 7 Q68 11 73 12 L80 18 M64 12 V19" fill="none"/>'
	armor += '<path d="M47 23 Q63 22 81 23 Q76 31 69 28 Q64 26 59 28 Q52 31 47 23Z" fill="#412922"/><path d="M48 29 Q53 35 59 32 Q64 29 69 32 Q75 35 80 29 M64 37 V41" fill="none"/>'
	armor += '<rect x="57" y="31" width="14" height="6.5" rx="2" fill="#fffaf1" stroke-width="1.6"/><path d="M60.5 32 V37 M64 32 V37 M67.5 32 V37 M57 34 H71" stroke-width="1.25"/>'
	if ramen:
		armor += '<path d="M80 21 Q90 21 88 28 Q81 30 80 21Z M45 22 Q46 3 64 3 Q82 3 83 22 Q63 19 45 22Z" fill="#fffaf1"/><path d="M48 18 L51 15 M77 14 L80 18" stroke-width="1.6"/>'
	if pochette:
		armor += '<path d="M44 38 L79 68" stroke-width="5"/><path d="M44 38 L79 68" stroke="#fde1df" stroke-width="2.2"/>'
		armor += '<path d="M74 65 Q69 58 75 58 L79 61 L86 60 Q89 54 93 58 L92 65 Q101 78 83 81 Q66 81 74 65Z" fill="#f69eae"/><ellipse cx="83" cy="73" rx="7" ry="5" fill="#fff4ed" stroke="none"/><path d="M79 68 V69 M87 68 V69 M81 73 Q83 76 85 73" stroke-width="2"/>'
	match action:
		"welcome":
			# The ramen counter opens toward the right, away from the left dining seat.
			if ramen:
				armor += '<g transform="translate(122 0) scale(-1 1)">'
			armor += '<path d="M43 63 Q44 73 35 70 Q28 70 24 51 L33 47 L41 59 M22 49 Q17 44 19 33 Q22 30 24 39 V29 Q27 25 29 30 L30 38 Q37 28 36 37 L34 46 Q30 54 22 49Z"/>'
			armor += '<path d="M22 43 Q26 41 31 43 M30 33 L32 31" fill="none"/>'
			if ramen:
				armor += '</g><path d="M43 57 Q34 56 34 64 Q37 73 42 74 L49 75 Q53 73 48 67Z"/>'
			else:
				armor += '<path d="M92 60 Q105 69 99 80 Q93 86 89 79 L94 70Z"/>'
		"work":
			if ramen:
				armor += '<path d="M44 59 Q64 38 84 59Z" fill="#fce4a5"/><path d="M48 56 Q55 43 57 55 Q65 44 67 54 L75 48 L82 56" fill="#98b768"/><ellipse cx="72" cy="53" rx="7" ry="4" fill="#b27252"/>'
				armor += '<path d="M41 57 H87 Q85 72 72 74 V78 H56 V74 Q43 72 41 57Z" fill="#fff7ed"/><path d="M45 62 H83" stroke="#ce6553" stroke-width="3"/>'
			else:
				armor += '<path d="M43 54 L57 50 Q64 56 71 50 L85 54 L94 67 L82 73 L79 68 V87 H49 V68 L46 73 L34 67Z" fill="#9bd4e8"/><path d="M55 52 L64 61 L73 52 M64 61 V87 M70 68 H76 V73 H70Z" fill="none" stroke-width="1.8"/><path d="M40 62 L48 67 M80 67 L88 62 M50 82 H78" stroke="#fffaf4" stroke-width="2.5"/>'
			var hand_y := 65 if ramen else 56
			armor += '<g transform="translate(0 %d)"><ellipse cx="42" rx="7" ry="6"/><ellipse cx="86" rx="7" ry="6"/><path d="M40 0 H48 M80 0 H88" stroke-width="1.5"/></g>' % hand_y
		"idle":
			if ramen:
				armor += '<path d="M37 59 Q41 51 50 57 L85 67 Q88 78 71 75 L44 69 Q36 66 37 59Z M91 59 Q87 53 81 55 L43 67 Q38 78 55 75 L85 69 Q92 66 91 59Z"/><path d="M69 59 Q74 62 72 67" fill="none"/>'
			elif pochette:
				armor += '<path d="M35 59 Q47 52 56 76 L49 82 Q35 77 35 59Z M92 58 Q97 55 101 73 L93 79 L89 70Z"/><path d="M47 76 Q52 70 59 78 L58 86 Q50 91 47 76Z M91 76 Q98 70 101 78 Q101 84 94 86 Q89 84 91 76Z"/>'
			else:
				armor += '<path d="M36 61 Q40 54 59 66 L57 74 Q35 78 36 61Z M92 61 Q88 54 69 66 L71 74 Q93 78 92 61Z"/><path d="M52 64 Q63 61 64 71 Q71 61 76 64 V75 H52Z"/>'
		"point":
			armor += '<path d="M40 65 L21 52 L27 43 L48 56 M30 48 Q31 42 25 40 L13 33 Q8 33 12 38 L19 44 Q14 52 26 53Z"/>'
			armor += '<path d="M60 52 L84 50 L86 76 L62 78Z" fill="#8ecad8"/><path d="M65 58 H79 M66 64 H75" stroke="#fffdf2" stroke-width="3"/><circle cx="85" cy="67" r="7"/>'
		"ticket":
			armor += '<path d="M35 65 Q38 57 51 62 L59 68 L54 75 Q43 77 35 65 M82 58 L76 43 L87 40 L94 62 Q93 72 84 67Z"/>'
			armor += '<path d="M74 37 L89 32 L95 53 L80 58Z" fill="#e6b671"/><path d="M80 42 L87 40 M82 47 L89 45"/><circle cx="86" cy="56" r="6"/><circle cx="55" cy="68" r="6"/>'
		"paper":
			armor += '<path d="M44 51 L79 48 L82 75 L48 79Z" fill="#fff3d2"/><path d="M51 57 L70 55 M52 63 L73 61 M54 69 L66 67" stroke-width="1.8"/><circle cx="74" cy="69" r="3" fill="#db7151" stroke="none"/><circle cx="46" cy="63" r="7"/><circle cx="82" cy="60" r="7"/>'
		"reward":
			armor += '<path d="M55 49 L73 49 L68 55 Q94 77 64 78 Q34 77 60 55Z" fill="#c38c61"/><path d="M56 54 L72 54" stroke="#76503f" stroke-width="4"/><circle cx="64" cy="67" r="6" fill="#ffda66"/><circle cx="48" cy="66" r="7"/><circle cx="80" cy="66" r="7"/>'
	return armor + '</g>'
