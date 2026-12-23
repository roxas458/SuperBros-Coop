extends Node2D

const Player = preload("res://scripts/player.gd")
var players: Array[CharacterBody2D] = []
var camera: Camera2D
var world: Node2D
var levels: Array = []
var level_index: int = 0
var coins: int = 0
var score: int = 0
var collectibles: Array[Node2D] = []
var enemies: Array[Node2D] = []
var blocks: Array[StaticBody2D] = []
var hud: Label
var shop: VBoxContainer
var playing: bool = false
var menu: VBoxContainer
var touch: Control
var shield: Array[bool] = [false,false]
var magnet: bool = false
var immunity: Array[float] = [0.0,0.0]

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
	levels = JSON.parse_string(FileAccess.get_file_as_string("res://data/worlds.json"))
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16,12)
	layer.add_child(hud)
	shop = VBoxContainer.new()
	shop.position = Vector2(320,130)
	layer.add_child(shop)
	for item in [["Heal both (15)",15,0],["Shield (25)",25,1],["Magnet (30)",30,2],["Next world",0,3]]:
		var button := Button.new()
		button.text = item[0]
		button.pressed.connect(buy.bind(int(item[1]),int(item[2])))
		shop.add_child(button)
	shop.hide()
	menu = VBoxContainer.new()
	menu.position = Vector2(360,140)
	layer.add_child(menu)
	var title := Label.new()
	title.text = "SUPER BROS CO-OP"
	menu.add_child(title)
	for entry in ["New game","Continue","Quit"]:
		var button := Button.new()
		button.text = entry
		button.pressed.connect(menu_action.bind(entry))
		menu.add_child(button)
		if entry == "Continue":
			button.disabled = not FileAccess.file_exists("user://progress.json")
	touch = Control.new()
	layer.add_child(touch)
	touch.hide()
	for i in range(2):
		for j in range(4):
			var action := "p%d_%s" % [i+1,actions[j]]
			var joy := InputEventJoypadButton.new()
			joy.device = i
			joy.button_index = [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_A,JOY_BUTTON_B][j]
			InputMap.action_add_event(action,joy)
			var key := TouchScreenButton.new()
			var shape := RectangleShape2D.new()
			shape.size = Vector2(64,64)
			key.shape = shape
			key.position = Vector2(45+i*620+j*72,490)
			key.action = action
			var label := Label.new()
			label.text = ["<",">","Jump","Skill"][j]
			label.position = Vector2(-24,-12)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key.add_child(label)
			touch.add_child(key)

func menu_action(entry: String) -> void:
	if entry == "Quit":
		get_tree().quit()
		return
	var saved: Dictionary = {}
	if entry == "Continue" and FileAccess.file_exists("user://progress.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://progress.json"))
		if parsed is Dictionary:
			saved = parsed
	level_index = clampi(int(saved.get("level",0)),0,levels.size()-1)
	coins = maxi(0,int(saved.get("coins",0)))
	score = maxi(0,int(saved.get("score",0)))
	magnet = bool(saved.get("magnet",false))
	var saved_shield: Array = saved.get("shield",[false,false])
	for i in range(2):
		shield[i] = bool(saved_shield[i]) if saved_shield.size() == 2 else false
	menu.hide()
	load_world()
	var health: Array = saved.get("hp",[3,3])
	if health.size() == 2:
		for i in range(2):
			players[i].hp = clampi(int(health[i]),1,5)
	touch.visible = DisplayServer.is_touchscreen_available()

func visual(parent: Node2D, size: Vector2, color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	var h := size / 2.0
	polygon.polygon = PackedVector2Array([Vector2(-h.x,-h.y),Vector2(h.x,-h.y),h,Vector2(-h.x,h.y)])
	polygon.color = color
	parent.add_child(polygon)
	return polygon

func load_world() -> void:
	var health: Array[int] = [3,3]
	for i in range(players.size()):
		health[i] = maxi(1,players[i].hp)
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	players.clear()
	collectibles.clear()
	enemies.clear()
	blocks.clear()
	world = Node2D.new()
	add_child(world)
	var data: Dictionary = levels[level_index]
	RenderingServer.set_default_clear_color([Color.SKY_BLUE,Color.MIDNIGHT_BLUE,Color.LIGHT_BLUE,Color.DARK_RED][level_index])
	for p in data.platforms:
		var rect := Rect2(p[0],p[1],p[2],p[3])
		var body := StaticBody2D.new()
		body.position = rect.get_center()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		body.add_child(collider)
		var kind: String = p[4] if p.size() > 4 else "ground"
		body.set_meta("kind",kind)
		body.set_meta("used",false)
		if kind == "pipe":
			body.set_meta("target",Vector2(p[5],p[6]))
		visual(body,rect.size,Color.GOLD if kind == "question" else Color.GREEN if kind == "pipe" else Color.FOREST_GREEN)
		world.add_child(body)
		blocks.append(body)
	for c in data.coins:
		spawn_coin(Vector2(c[0],c[1]))
	for e in data.enemies:
		var enemy := Node2D.new()
		var boss: bool = e.size() > 3
		enemy.position = Vector2(e[0],e[1]) + Vector2(17,16)
		enemy.set_meta("origin",enemy.position.x)
		enemy.set_meta("range",float(e[2]))
		enemy.set_meta("speed",156.0 if boss else 108.0)
		enemy.set_meta("hp",20 if boss else 1)
		enemy.set_meta("boss",boss)
		visual(enemy,Vector2(68,68) if boss else Vector2(34,32),Color.DARK_RED if boss else Color.SADDLE_BROWN)
		world.add_child(enemy)
		enemies.append(enemy)
	for i in range(2):
		var player := Player.new()
		player.player_id = i + 1
		player.hp = health[i]
		player.ice = data.ice
		player.position = Vector2(76+i*40,380)
		world.add_child(player)
		players.append(player)
	camera = Camera2D.new()
	camera.position = Vector2(480,270)
	camera.position_smoothing_enabled = true
	world.add_child(camera)
	var flag := Node2D.new()
	flag.position = Vector2(data.goal,350)
	visual(flag,Vector2(8,220),Color.WHITE)
	world.add_child(flag)
	playing = true
	shop.hide()

func spawn_coin(pos: Vector2) -> void:
	var coin := Node2D.new()
	coin.position = pos
	visual(coin,Vector2(16,16),Color.GOLD)
	world.add_child(coin)
	collectibles.append(coin)

func damage(i: int) -> void:
	if immunity[i] > 0:
		return
	immunity[i] = 1.25
	if shield[i]:
		shield[i] = false
		return
	players[i].hp = maxi(0,players[i].hp-1)
	if players[i].hp == 0:
		players[i].hide()
		players[i].set_physics_process(false)

func _physics_process(delta: float) -> void:
	if not playing:
		return
	var boss_alive := false
	for enemy in enemies:
		var speed: float = enemy.get_meta("speed")
		enemy.position.x += speed * delta
		var origin: float = enemy.get_meta("origin")
		var span: float = enemy.get_meta("range")
		if absf(enemy.position.x-origin) > span:
			enemy.position.x = clampf(enemy.position.x,origin-span,origin+span)
			enemy.set_meta("speed",-speed)
		boss_alive = boss_alive or bool(enemy.get_meta("boss"))
	var center := 0.0
	var alive := 0
	var goal := false
	for i in range(2):
		var p: CharacterBody2D = players[i]
		immunity[i] = maxf(0.0,immunity[i]-delta)
		if p.hp == 0:
			continue
		alive += 1
		center += p.position.x
		if p.position.y > 640:
			damage(i)
			p.position = Vector2(76+i*40,380)
			p.velocity = Vector2.ZERO
		for j in range(p.get_slide_collision_count()):
			var hit := p.get_slide_collision(j)
			var b: Object = hit.get_collider()
			if b is StaticBody2D and b.has_meta("kind"):
				if b.get_meta("kind") == "question" and hit.get_normal().y > 0.5 and not b.get_meta("used"):
					b.set_meta("used",true)
					spawn_coin(b.position-Vector2(0,36))
					score += 100
				if b.get_meta("kind") == "pipe" and hit.get_normal().y < -0.5 and Input.is_action_just_pressed("p%d_special" % (i+1)):
					p.position = b.get_meta("target")
					p.velocity = Vector2.ZERO
		for coin in collectibles.duplicate():
			var distance := p.position.distance_to(coin.position)
			if magnet and distance < 180:
				coin.position = coin.position.move_toward(p.position,300*delta)
			if distance < 28:
				collectibles.erase(coin)
				coin.queue_free()
				coins += 1
				score += 50
		for enemy in enemies.duplicate():
			var boss: bool = enemy.get_meta("boss")
			var size := Vector2(68,68) if boss else Vector2(34,32)
			if Rect2(p.position-Vector2(16,22),Vector2(32,44)).intersects(Rect2(enemy.position-size/2,size)):
				if p.velocity.y > 0 and p.position.y < enemy.position.y-size.y/2:
					p.velocity.y = -600
					var hp: int = enemy.get_meta("hp")-1
					enemy.set_meta("hp",hp)
					if hp <= 0:
						enemies.erase(enemy)
						enemy.queue_free()
						score += 2000 if boss else 200
				else:
					damage(i)
		goal = goal or p.position.x >= float(levels[level_index].goal)
	hud.text = "%s | P1: %d P2: %d | Coins: %d | Score: %d" % [levels[level_index].name,players[0].hp,players[1].hp,coins,score]
	if alive == 0:
		playing = false
		hud.text = "Game over"
	elif goal and not boss_alive:
		playing = false
		magnet = false
		for p in players:
			p.set_physics_process(false)
		shop.show()
	else:
		camera.position.x = maxf(480.0,center/alive)

func buy(cost: int, item: int) -> void:
	if playing or coins < cost:
		return
	coins -= cost
	match item:
		0:
			for p in players:
				p.hp = mini(5,p.hp+1)
		1:
			shield = [true,true]
		2:
			magnet = true
		3:
			if level_index == levels.size()-1:
				shop.hide()
				hud.text = "Victory! Score: %d" % score
				return
			level_index += 1
			var file := FileAccess.open("user://progress.json",FileAccess.WRITE)
			if file:
				file.store_string(JSON.stringify({"level":level_index,"coins":coins,"score":score,"hp":[players[0].hp,players[1].hp],"shield":shield,"magnet":magnet}))
			load_world()
