extends Node3D

var is_open = false

func _process(_delta):
	if Input.is_action_just_pressed("interact"):
		if is_open:
			$AnimationPlayer.play_backwards("open_chest")
			is_open = false
		else:
			$AnimationPlayer.play("open_chest")
			is_open = true
