extends Node2D

# The three close-up poses share the ground pivot, not the standing ear height.
# Headgear and paws are painted in the same coordinates as the flight portrait.
const HEIGHT := 77.0
const INK := Color("#432829")
const RIM := Color("#eae9e8")
const ROTOR := Color("#fff1bc")
const USAGI := Color("#ffedc7")
const PINK := Color("#ff98af")
const BLUE := Color("#69b4e1")
const ART := "res://assets/candidates/v2_ticket_flight/"

var resident := ""
var portrait: Texture2D
var crop := Rect2()
var body_box := Rect2()
var crown := 0.0
var span := 1.0
var progress := 0.0


func prepare(id: String, height: float, width: float) -> void:
	resident = id
	crown = -height
	span = clampf(width / 34.0, 0.79, 1.09)
	if id not in ["chiikawa", "hachiware", "usagi"]:
		return
	var path := ART + id + ".png"
	if not ResourceLoader.exists(path):
		return
	portrait = load(path) as Texture2D
	crop = Rect2(portrait.get_image().get_used_rect())
	# Hachiware's trailing scarf widens the silhouette to the left and
	# the blue tail extends below the feet. Use the centre of the canvas.
	var feet := 575.0 - crop.position.y if id == "hachiware" else crop.size.y
	var fit := HEIGHT / feet
	var x := (crop.position.x - portrait.get_width() * 0.5) * fit
	body_box = Rect2(Vector2(x, -HEIGHT), crop.size * fit)
	crown = body_box.position.y
	span = 1.0


func advance(t: float, air: float) -> void:
	progress = clampf(t, 0.0, 1.0)
	position.y = -air
	queue_redraw()


func _draw() -> void:
	if portrait != null:
		draw_texture_rect_region(portrait, body_box, crop)
		_carried_prop()
	var attached := smoothstep(0.0, 0.115, progress) * (1.0 - smoothstep(0.9, 1.0, progress))
	var top := Vector2(0, crown - 97.0 * (1.0 - attached))
	var hub := top + Vector2.UP * 18.0
	_line([top, hub], RIM, 2.9)
	draw_circle(top, 3.5, INK, true, -1.0, true)
	draw_circle(top, 2.0, RIM, true, -1.0, true)
	draw_set_transform(top, 0.0, Vector2(span, 1))
	_headband()
	draw_set_transform(Vector2.ZERO)
	_rotor(hub)


func _fill(points: PackedVector2Array, color: Color, thickness: float = 1.65) -> void:
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, INK, thickness, true)


func _line(points: PackedVector2Array, color: Color, thickness: float) -> void:
	draw_polyline(points, INK, thickness + 3.1, true)
	draw_polyline(points, color, thickness, true)


func _headband() -> void:
	# The long middle point descends between the brows. The two outer
	# points follow the contour above the ears.
	if resident == "usagi":
		_fill([Vector2(-22, 4), Vector2(-12, 1.1), Vector2(-6, 0), Vector2(-6, -2.4),
			Vector2(8, -1.8), Vector2(21, -0.2), Vector2(17.5, 12), Vector2(16, 3.1),
			Vector2(0, 2.4), Vector2(-2.6, 14.7), Vector2(-5.5, 3.2), Vector2(-17, 6.3),
			Vector2(-16.9, 15.2)], RIM, 1.35)
		draw_line(Vector2(-6, 0), Vector2(-5.5, 3.2), INK, 1.0, true)
		return
	var drop := 25.0 if portrait != null else 10.0
	var arch := 7.0
	_fill([Vector2(-21,arch),Vector2(-12,0),Vector2(-4,-2),Vector2(4,-2),
		Vector2(12,0),Vector2(21,arch),Vector2(18,drop-0.5),Vector2(16,arch+2),
		Vector2(10,4),Vector2(3,2),Vector2(0,drop+1),Vector2(-3,2),Vector2(-10,4),
		Vector2(-16,arch+2),Vector2(-18,drop-0.5)], RIM)
	draw_line(Vector2(-2.4,0), Vector2(-2.9,2.5), INK, 1.2, true)


func _rotor(hub: Vector2) -> void:
	# Turn four rounded petals in a tilted plane. Keep their outlines
	# at a constant screen weight as the rear petal recedes.
	var angle := -0.72 + TAU * 8.0 * progress
	for blade in 4:
		var turn := angle + float(blade) * PI * 0.5
		var fan := PackedVector2Array()
		for i in 21:
			var a := i * TAU / 21
			var x := 13.7 + 12.5 * cos(a)
			var v := Vector2(x, 8.5 * sin(a) * (0.72 + 0.28 * cos(a))).rotated(turn)
			fan.append(hub + Vector2(v.x, 0.46 * v.y))
		_fill(fan, ROTOR, 1.2)
	draw_circle(hub, 3.4, INK, true, -1.0, true)
	draw_circle(hub, 2.1, ROTOR, true, -1.0, true)


func _carried_prop() -> void:
	var rabbit := resident == "usagi"
	var paint := USAGI if rabbit else Color("#fffdfa")
	var color := Color("#ffce6a") if rabbit else BLUE if resident == "hachiware" else PINK
	var line_y := -18.0 if rabbit else -16.0
	var angle := 0.0 if rabbit else 0.21
	draw_set_transform(Vector2(0, line_y),angle)
	if rabbit:
		for end in [-43, 43]:
			draw_circle(Vector2(end, 0), 2.25, INK, true, -1.0, true)
		draw_line(Vector2(-43, 0), Vector2(43, 0), INK, 4.5, true)
		for end in [-43, 43]:
			draw_circle(Vector2(end, 0), 1.2, Color.WHITE, true, -1.0, true)
		draw_line(Vector2(-43, 0), Vector2(43, 0), Color.WHITE, 2.4, true)
		draw_line(Vector2(-37, 0), Vector2(37, 0), color, 2.4, true)
		for edge in [-37, 37]:
			draw_line(Vector2(edge, -1.5), Vector2(edge, 1.5), INK, 1.1, true)
	else:
		_line([Vector2(-32,0),Vector2(32,0)],color,3.1)
		for side in [-1,1]:
			var prong := PackedVector2Array([Vector2(-29,0),Vector2(-32,side*4),
				Vector2(-37,side*5.6),Vector2(-41,side*4.3),Vector2(-46,side*6)])
			_line(prong,color,2.6)
			draw_line(Vector2(23+side*3, -1.7), Vector2(23+side*3,1.7), INK,1.35,true)
		draw_line(Vector2(21,-0.1),Vector2(25,-0.1),Color.WHITE,3.0,true)
	var gap := 17.0 if rabbit else 13.0
	for side in [-1,1]:
		draw_set_transform(Vector2(0,line_y) + Vector2(side * gap, -1.0).rotated(angle),
			angle, Vector2(side,1))
		var paw := PackedVector2Array([Vector2(3.0, -4.4), Vector2(3.6, -3.8),
			Vector2(3.9, -2.5), Vector2(3.75, -0.8), Vector2(3.1, 0.8), Vector2(2.2, 1.8),
			Vector2(0.7, 2.5), Vector2(-1.1, 2.6), Vector2(-2.7, 2.1), Vector2(-3.6, 1),
			Vector2(-3.7, -0.2), Vector2(-3.2, -1.4), Vector2(-2.4, -2.1),
			Vector2(-1.3, -2.6), Vector2(-0.5, -2.6)])
		draw_colored_polygon(paw, paint)
		draw_polyline(paw, INK, 1.25, true)
	draw_set_transform(Vector2.ZERO)
