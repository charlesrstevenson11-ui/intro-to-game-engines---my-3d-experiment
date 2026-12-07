extends Node3D

var speed: float = 20.0

func _ready():
	await get_tree().create_timer(2.0).timeout
	queue_free()
	
func _process(delta):
	global_position += -global_transform.basis.z.normalized() * speed * delta
