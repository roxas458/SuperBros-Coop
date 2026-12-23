extends CharacterBody2D

var player_id: int = 1
var hp: int = 3
var cooldown: float = 0.0
var ice: bool = false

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
	draw_rect(Rect2(-16, -22, 32, 44), Color.CORAL if player_id == 1 else Color.SEA_GREEN)
	draw_rect(Rect2(-10, -16, 20, 14), Color.WHEAT)
