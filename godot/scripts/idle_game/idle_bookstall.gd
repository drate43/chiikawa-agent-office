extends Sprite2D

# One book moves between two existing residents. Neither a queued visit nor a
# reservation makes a seller appear. Their normal outings own both lifetimes.
const OWNER := "kani"
const SHOP := "bookshop_visit"
const SHIFT_SECONDS := 32.0
const BROWSE_SECONDS := 2.6
const PASS_SECONDS := 1.8
const BOOK_SIZE := Vector2(23, 21)
# Local x of the book between Kani's paws until the buyer takes it.
const OFFER_X := [-6.0, -10.0, -15.0, -20.0]
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")

var seller: Node2D
var customer: Node2D
var sold := false
var progress := 0.0
var _started := -1.0


func _ready() -> void:
	texture = preload("res://assets/candidates/kani_toon_v2/kani_v1_offer/book.png")
	scale = BOOK_SIZE / texture.get_size()
	z_index = 3
	hide()


func caption() -> String:
	if seller == null:
		return "헌책방 · 책 구경 중" if customer != null else "헌책방"
	if customer == null:
		return "헌책방 · 카니가 책을 정리해요"
	if sold:
		return "헌책방 · 헌책 한 권을 샀어요"
	if visible:
		return "헌책방 · 카니가 책을 건네요"
	return "헌책방 · 책을 고르고 있어요"


func sync(world: Node) -> void:
	var keeper: Node2D
	var reader: Node2D
	var time_left := INF
	for index in world.resident_states.size():
		var state: Dictionary = world.resident_states[index]
		if state.action != SHOP or state.phase != "act" or world.live_requests.has(index) \
				or world.live_releases.has(index) or world.character_engine.owner(world, index) != EngineRules.Owner.ROUTINE:
			continue
		var actor: Node2D = world.resident_nodes[index]
		if not actor.visible or actor.position.distance_to(world.path_graph.get_point_position(state.goal_id)) > 1.0:
			continue
		if state.id == OWNER:
			keeper = actor
		else:
			reader = actor
		time_left = minf(time_left, state.remaining)
	if keeper != seller or reader != customer:
		# Never restore a pose on a departing actor. Live work and events own it.
		if visible:
			if keeper != null and keeper == seller:
				keeper.play_action("bookseller", Vector2.DOWN)
			if reader != null and reader == customer:
				reader.play_action("bookbrowse", Vector2.DOWN)
		hide()
		sold = false
		_started = -1.0
		seller = keeper
		customer = reader
		if seller != null and customer != null and time_left > BROWSE_SECONDS + PASS_SECONDS:
			_started = world.game_seconds
			seller.show_cue(world._arrival_cue(SHOP, OWNER), 1.6)
	if _started < 0.0 or sold:
		return
	var elapsed: float = world.game_seconds - _started
	if elapsed < BROWSE_SECONDS:
		return
	if not visible:
		world.resident_habits.cancel(customer.character_id)
		customer.play_action("look", Vector2.RIGHT)
		world.resident_habits.cancel(OWNER)
		seller.play_action("book_offer", Vector2.DOWN)
		seller.sprite.pause()
		scale = BOOK_SIZE * seller.standing_scale / texture.get_size()
		seller.show_cue("…이 한 권이지?", PASS_SECONDS)
		show()
	progress = clampf((elapsed - BROWSE_SECONDS) / PASS_SECONDS, 0.0, 1.0)
	seller.sprite.frame = mini(7, int(progress * 8))
	position = handoff_point(seller.position, customer.position)
	if progress >= 1.0:
		hide()
		sold = true
		customer.play_action("look", Vector2.RIGHT)
		seller.play_action("bookseller", Vector2.DOWN)
		seller.show_cue("…사 줘서 고마워.", 2.5)


func handoff_point(from: Vector2, to: Vector2, magnification := 1.0) -> Vector2:
	var frame := mini(OFFER_X.size() - 1, int(progress * 8))
	var offered: Vector2 = from + Vector2(OFFER_X[frame], -27) * seller.standing_scale * magnification
	var received: Vector2 = to + Vector2(20, -26) * customer.standing_scale * magnification
	return offered.lerp(received, smoothstep(3.0, 6.0, progress * 8))
