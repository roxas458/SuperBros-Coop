extends CharacterBody2D

var player_id: int = 1
var hp: int = 3
var cooldown: float = 0.0
var ice: bool = false
var facing: int = 1
var shielded: bool = false
var invulnerable: float = 0.0

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 44)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	collision_layer = 2
	collision_mask = 1

func _physics_process(delta: float) -> void:
	var prefix := "p%d_" % player_id
	var direction := Input.get_axis(prefix + "left", prefix + "right")
	if direction != 0:
		facing = int(direction)
	queue_redraw()
	var speed := 312.0 if player_id == 1 else 276.0
	cooldown = maxf(0.0, cooldown - delta)
	if cooldown < 0.55:
		velocity.x = move_toward(velocity.x, direction * speed, (1620.0 if ice else 3960.0) * delta)
	if is_on_floor() and Input.is_action_just_pressed(prefix + "jump"):
		velocity.y = -690.0 if player_id == 1 else -780.0
	if not is_on_floor():
		var gravity := 1980.0
		if player_id == 2 and velocity.y > 0 and Input.is_action_pressed(prefix + "special"):
			gravity = 504.0
		velocity.y += gravity * delta
	if player_id == 1 and cooldown == 0.0 and direction != 0 and Input.is_action_just_pressed(prefix + "special"):
		velocity.x = direction * 840.0
		cooldown = 0.75
	move_and_slide()

func _draw() -> void:
	if invulnerable > 0 and int(invulnerable * 15) % 2 == 0:
		return
	draw_rect(Rect2(-12,-8,24,30),Color("#ef4444") if player_id == 1 else Color("#22c55e"))
	draw_rect(Rect2(-10,-18,20,14),Color("#ffdbac"))
	var hat := Color("#b91c1c") if player_id == 1 else Color("#15803d")
	draw_rect(Rect2(-12,-22,24,6),hat)
	draw_rect(Rect2(-4 if facing == 1 else -16,-19,18,3),hat)
	draw_rect(Rect2(4 if facing == 1 else -8,-14,3,4),Color.BLACK)
	if shielded:
		draw_arc(Vector2.ZERO,28,0,TAU,40,Color("#38bdf8"),3,true)
