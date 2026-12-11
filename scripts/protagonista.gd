@tool
extends CharacterBody2D

const SPEED := 222.0

var touch_direction := Vector2.ZERO
var can_move := true
var _facing := Vector2.UP
var _stride := 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var direction := Vector2.ZERO
	if can_move:
		direction = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		if touch_direction != Vector2.ZERO:
			direction = touch_direction
	velocity = direction * SPEED
	if direction != Vector2.ZERO:
		_facing = direction
	move_and_slide()

	if get_real_velocity().length_squared() > 16.0:
		_stride += delta * 16.0
	else:
		_stride = 0.0
	queue_redraw()


func look_at_point(point: Vector2) -> void:
	_facing = global_position.direction_to(point)
	queue_redraw()


func _draw() -> void:
	var step := sin(_stride) * 4.0
	var side := Vector2(_facing.x * 3.0, 0)
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 22.0, Color("#10151abb"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(-7, -1 + step), 5.0, Color("#221e25"), true, -1.0, true)
	draw_circle(Vector2(7, -1 - step), 5.0, Color("#221e25"), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11, -26), Vector2(11, -26), Vector2(17, -7), Vector2(9, -2),
		Vector2(-13, -4), Vector2(-16, -11),
	]), Color("#35575c"))
	draw_line(Vector2(-11, -22), Vector2(-14, -9), Color("#527b77"), 3.0, true)
	draw_line(Vector2(10, -22), Vector2(15, -8), Color("#273b44"), 4.0, true)
	draw_line(Vector2(-12, -13), Vector2(13, -13), Color("#263037"), 3.0, true)
	draw_circle(Vector2(0, -26), 10.0, Color("#b26e48"), true, -1.0, true)
	draw_circle(Vector2(0, -32) + side, 11.0, Color("#172830"), true, -1.0, true)
	draw_circle(Vector2(-1, -34) + side, 9.0, Color("#4c7776"), true, -1.0, true)
	draw_arc(Vector2(-1, -34) + side, 8.0, PI, TAU, 14, Color("#85a498"), 1.4, true)
	if _facing.y >= -0.35:
		draw_circle(Vector2(1, -26) + side, 5.0, Color("#d3a980"), true, -1.0, true)
		draw_circle(Vector2(2, -25) + side, 2.2, Color("#dfad66"), true, -1.0, true)
	else:
		draw_line(Vector2(5, -27), Vector2(11, -18), Color("#c38954"), 4.0, true)
