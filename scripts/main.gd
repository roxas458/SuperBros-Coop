extends Node2D

const Player = preload("res://scripts/player.gd")
var players: Array[CharacterBody2D] = []
var camera: Camera2D

func _ready() -> void:
	var keys := [[KEY_A, KEY_D, KEY_W, KEY_S], [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]]
	var actions := ["left", "right", "jump", "special"]
	for i in range(2):
		for j in range(4):
			var action := "p%d_%s" % [i + 1, actions[j]]
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[i][j]
			InputMap.action_add_event(action, event)
	for rect in [Rect2(0,460,900,80), Rect2(260,340,120,24), Rect2(550,270,140,24), Rect2(980,460,950,80), Rect2(1250,340,160,24), Rect2(1520,280,160,24)]:
		var body := StaticBody2D.new()
		body.position = rect.get_center()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		body.add_child(collider)
		var visual := Polygon2D.new()
		var h: Vector2 = rect.size / 2
		visual.polygon = PackedVector2Array([Vector2(-h.x,-h.y), Vector2(h.x,-h.y), h, Vector2(-h.x,h.y)])
		visual.color = Color.FOREST_GREEN
		body.add_child(visual)
		add_child(body)
	for i in range(2):
		var player := Player.new()
		player.player_id = i + 1
		player.position = Vector2(76 + i * 40, 380)
		add_child(player)
		players.append(player)
	camera = Camera2D.new()
	camera.position = Vector2(480,270)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5
	add_child(camera)

func _physics_process(_delta: float) -> void:
	for player in players:
		if player.position.y > 640:
			player.position = Vector2(76,380)
			player.velocity = Vector2.ZERO
	camera.position.x = maxf(480.0, (players[0].position.x + players[1].position.x) / 2.0)
