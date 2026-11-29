extends CharacterBody2D

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameLabel
@onready var cam: Camera2D = $Camera2D
@export var hand: Sprite2D
@export var item_resources: ItemData
@export var item_world_scene: PackedScene 
@export var player_nickname: String = "":
	set(value):
		player_nickname = value
		if name_label:
			name_label.text = value

var is_tool_drawn: bool = false
var equipped_tool: ItemData
var speed: int = 25
var is_sitting: bool = false

const SPAWN := Vector2(104, 64)
const MAP_RECT := Rect2(0, 0, 224, 127)

func _enter_tree() -> void:
	# Назначаем владельцем персонажа того игрока, чей сетевой ID записан в имени узла
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	if is_multiplayer_authority():
		cam.enabled = true
		cam.zoom = Vector2(2, 2)
		cam.limit_left = int(MAP_RECT.position.x)
		cam.limit_top = int(MAP_RECT.position.y)
		cam.limit_right = int(MAP_RECT.position.x + MAP_RECT.size.x)
		cam.limit_bottom = int(MAP_RECT.position.y + MAP_RECT.size.y)
		player_nickname = Global.player_name if Global.player_name != "" else "Игрок"
		
		# Выдаем стартовый предмет только своему персонажу
		if item_resources:
			Global.add_item(item_resources)
			
		## Ставим свой ник и отправляем его всем остальным
		var my_nick = Global.player_name if Global.player_name != "" else "Игрок"
		setup_nickname.rpc(my_nick)
		
		## Если позже зайдет новый игрок, повторно отправим ему свой ник
		multiplayer.peer_connected.connect(_on_peer_connected)
	else:
		cam.enabled = false
		# Запрашиваем ник у владельца этого персонажа (актуально для клиента при входе)
		request_nickname.rpc_id(get_multiplayer_authority())

func _on_peer_connected(_id: int) -> void:
	if is_multiplayer_authority():
		var my_nick = Global.player_name if Global.player_name != "" else "Игрок"
		setup_nickname.rpc(my_nick)

@rpc('any_peer', 'reliable')
func request_nickname() -> void:
	if is_multiplayer_authority():
		var my_nick = Global.player_name if Global.player_name != "" else "Игрок"
		setup_nickname.rpc_id(multiplayer.get_remote_sender_id(), my_nick)

@rpc('any_peer', 'call_local', 'reliable')
func setup_nickname(nick: String) -> void:
	name_label.text = nick
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
		
	Global.register_player(sender_id, nick)

func _physics_process(_delta: float) -> void:
	if not is_multiplayer_authority(): 
		return

	var chat_input = get_tree().current_scene.get_node_or_null("ChatUI/Panel/VBoxContainer/ChatInput")
	if chat_input and chat_input.has_focus():
		velocity = Vector2.ZERO
		anim.play("idle")
		return


	var input := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)
	velocity = input.normalized() * speed
	
	if input.x > 0:
		anim.flip_h = true
		if hand: hand.flip_h = true
	elif input.x < 0:
		anim.flip_h = false
		if hand: hand.flip_h = false
		
	if input != Vector2.ZERO:
		anim.play("walk")
	else:
		anim.play("idle")
		
	move_and_slide()
	
	position.x = clamp(position.x, MAP_RECT.position.x, MAP_RECT.position.x + MAP_RECT.size.x)
	position.y = clamp(position.y, MAP_RECT.position.y, MAP_RECT.position.y + MAP_RECT.size.y)
	
	if input.x > 0:
		anim.flip_h = true
		if hand: hand.flip_h = true
	elif input.x < 0:
		anim.flip_h = false
		if hand: hand.flip_h = false
		
	if input != Vector2.ZERO:
		anim.play("walk")
	else:
		anim.play("idle")
		
	move_and_slide()

func _unhandled_input(event):
	# Запрещаем управление инвентарем и инструментами чужого игрока
	if not is_multiplayer_authority(): 
		return
		
	if event.is_action_pressed('use_tool'):
		use_equipped_tool()
	if event.is_action_pressed('next_item'):
		change_selection(1)
	if event.is_action_pressed('prev_item'):
		change_selection(-1)     
	if event.is_action_pressed('drop_item'):
		drop_item()  

func change_selection(direction: int):
	if Global.inventory.size() == 0: 
		return
		
	Global.active_slot_index = (Global.active_slot_index + direction) % Global.inventory.size()
	if Global.active_slot_index < 0: 
		Global.active_slot_index = Global.inventory.size() - 1
		
	update_hand_visual()
	
func update_hand_visual():
	if Global.inventory.size() > 0 and Global.active_slot_index >= 0:
		var item = Global.inventory[Global.active_slot_index]
		if item:
			hand.texture = item.icon
			equipped_tool = item if item.is_tool else null
		else:
			hand.texture = null
			equipped_tool = null
	else:
		hand.texture = null
		equipped_tool = null

func drop_item():
	if Global.inventory.size() > 0:
		var item_to_drop = Global.inventory[Global.active_slot_index]
		
		if item_to_drop.amount > 1:
			item_to_drop.amount -= 1
			var single_item = item_to_drop.duplicate()
			single_item.amount = 1 
			spawn_dropped_item(single_item)
		else:
			Global.inventory.remove_at(Global.active_slot_index)
			spawn_dropped_item(item_to_drop)
			
		Global.active_slot_index = clamp(Global.active_slot_index, 0, Global.inventory.size() - 1)
		Global.inventory_updated.emit()
		update_hand_visual()

func spawn_dropped_item(item_to_drop: ItemData):
	var drop_direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	var drop_pos = self.position + drop_direction * 20.0
	spawn_item_rpc.rpc(item_to_drop.resource_path, item_to_drop.amount, drop_pos)

@rpc("any_peer", "call_local", "reliable")
func spawn_item_rpc(res_path: String, amount: int, pos: Vector2):
	var new_item = item_world_scene.instantiate()
	var res = load(res_path).duplicate()
	res.amount = amount
	new_item.position = pos
	new_item.item_resources = res
	get_tree().current_scene.add_child(new_item)
	
func use_equipped_tool():
	if equipped_tool != null:
		is_tool_drawn = !is_tool_drawn
		if is_tool_drawn:
			hand.visible = true
			hand.texture = equipped_tool.icon
		else:
			hand.visible = false
			
