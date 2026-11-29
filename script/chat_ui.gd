extends CanvasLayer

@onready var chat_history = $Panel/VBoxContainer/ChatHistory
@onready var chat_input = $Panel/VBoxContainer/ChatInput
@onready var send_button = $Panel/VBoxContainer/SendButton

func _ready():
	send_button.pressed.connect(_on_send_pressed)
	chat_input.text_submitted.connect(_on_text_submitted)

	chat_input.release_focus()
	var custom_font = load("res://assets/ComicoroRu_0.ttf")
	
	if custom_font:
		chat_history.add_theme_font_override("normal_font", custom_font)
		chat_history.add_theme_font_override("bold_font", custom_font)
		chat_history.add_theme_font_override("italics_font", custom_font)
		chat_history.add_theme_font_override("mono_font", custom_font)

		chat_history.add_theme_font_size_override("normal_font_size", 8)
		chat_history.add_theme_font_size_override("bold_font_size", 8)
		chat_history.add_theme_font_size_override("italics_font_size", 8)
		chat_history.add_theme_font_size_override("mono_font_size", 8)

func _on_send_pressed():
	var text = chat_input.text.strip_edges()
	if text != "":
		send_message_rpc.rpc(text)
		chat_input.text = ""
		chat_input.release_focus()

func _on_text_submitted(_text):
	_on_send_pressed()

@rpc("any_peer", "call_local", "reliable")
func send_message_rpc(message_text: String):
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
		
	var sender_name = "Игрок " + str(sender_id)
	
	if Global.players_names.has(sender_id):
		sender_name = Global.players_names[sender_id]
	
	chat_history.append_text("[" + sender_name + "]: " + message_text + "\n")
	chat_history.scroll_to_line(chat_history.get_line_count() - 1)


func _unhandled_input(event):
	# Если поле в фокусе, блокируем управление игроком
	if chat_input.has_focus():
		if event is InputEventKey and event.pressed:
			get_viewport().set_input_as_handled()
