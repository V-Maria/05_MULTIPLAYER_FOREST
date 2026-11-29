extends Node2D

@export var item_resources: ItemData

func _on_area_2d_body_entered(body: Node2D) -> void:
	# Проверяем, что гриба коснулся игрок И это персонаж именно этого окна
	if body.name.is_valid_int() and body.is_multiplayer_authority():
		if Global.add_item(item_resources):
			# Отключаем коллизию сразу, чтобы гриб не поднялся дважды
			$Area2D.set_deferred("monitoring", false)
			destroy_mushroom.rpc()

@rpc("any_peer", "call_local", "reliable")
func destroy_mushroom() -> void:
	queue_free()
