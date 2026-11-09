extends Node3D

@onready var animation_player = $AnimationPlayer

func _on_area_3d_body_entered(body):
	animation_player.play("open")

func _on_area_3d_body_exited(body):
	animation_player.play("close")
