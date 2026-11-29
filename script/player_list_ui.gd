extends CanvasLayer

@onready var panel = $Panel
@onready var player_list_container = $Panel/VBoxContainer/PlayerList

func _ready():
	panel.visible = false
	multiplayer.peer_connected.connect(_on_players_changed)
	multiplayer.peer_disconnected.connect(_on_players_changed)

func _input(event):
	if event.is_action_pressed("show_players"):
		panel.visible = true
		update_list()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("show_players"):
		panel.visible = false
		get_viewport().set_input_as_handled()

func _on_players_changed(id = 0):
	if id != 0 and not multiplayer.get_peers().has(id) and id != multiplayer.get_unique_id():
		Global.remove_player(id)	
	if panel.visible:
		update_list()

func update_list():
	for child in player_list_container.get_children():
		child.queue_free()
	for id in Global.players_names:
		var label = Label.new()
		label.text = Global.players_names[id]
		label.add_theme_font_size_override("font_size", 8)

		label.add_theme_color_override("font_color", Color.CADET_BLUE)

		var custom_font = load("res://assets/ComicoroRu_0.ttf")
		if custom_font:
			label.add_theme_font_override("font", custom_font)
		player_list_container.add_child(label)
