extends SceneTree

const Visitor := preload("res://scripts/idle_game/idle_visitor_state.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE VISITOR FAIL: " + message)


func _run() -> void:
	var visitor := Visitor.new()
	visitor.configure(PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(100, 100)]), 100.0, 3.0)
	_check(visitor.start(), "visitor begins entry")
	_check(not visitor.start(), "a second visitor cannot overlap")
	visitor.tick(1.5)
	_check(visitor.snapshot().phase == "arriving" and visitor.snapshot().position.is_equal_approx(Vector2(100, 50)), "visitor walks along route")
	visitor.tick(0.5)
	_check(visitor.snapshot().phase == "visiting" and visitor.snapshot().position == Vector2(100, 100), "visitor arrives at location")
	visitor.tick(4.0)
	_check(visitor.snapshot().phase == "leaving" and visitor.snapshot().position == Vector2(100, 0), "visitor stays then follows route backward")
	visitor.tick(1.0)
	_check(visitor.snapshot().phase == "done" and not visitor.snapshot().visible, "visitor exits")
	_check(visitor.start(), "visitor can return in a later visit")
	visitor.tick(99.0)
	_check(visitor.snapshot().phase == "done", "large step completes all phases without duplication")
	visitor.configure(PackedVector2Array([Vector2.ZERO, Vector2.ZERO]), 100.0, 0.0)
	_check(visitor.start(), "duplicate route points are supported")
	visitor.tick(0.1)
	_check(visitor.snapshot().phase == "done", "zero length route terminates")
	visitor.configure(PackedVector2Array([Vector2.ZERO]), 100.0)
	_check(not visitor.start(), "invalid route cannot start")
	if failures == 0:
		print("IDLE VISITOR STATE PASS")
	quit(1 if failures else 0)
