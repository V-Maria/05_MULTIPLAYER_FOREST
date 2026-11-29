
extends Node2D

@export var item_resources: ItemData

func _on_area_2d_body_entered(body: Node2D) -> void:

	if not body.name.is_valid_int():
		return
		
	
	if body.is_multiplayer_authority():
		if body.equipped_tool and body.equipped_tool.name == "axe":
			
			var success = Global.add_item(item_resources)
			if success:
				
				destroy_object.rpc()

@rpc("any_peer", "call_local", "reliable")
func destroy_object() -> void:
	queue_free()
