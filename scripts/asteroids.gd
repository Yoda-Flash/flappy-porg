extends Node2D

signal scored
#this one tells the main scene "santa made it through the gap!"

func _on_score_zone_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		scored.emit()
