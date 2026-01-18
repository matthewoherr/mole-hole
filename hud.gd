extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass

func _on_player_stamina_changed(stamina_value: Variant) -> void:
	$Stamina.value = stamina_value
