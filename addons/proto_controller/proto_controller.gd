# ProtoController v1.0 by Brackeys
# CC0 License
# Intended for rapid prototyping of first-person games.
# Happy prototyping!

extends CharacterBody3D

## Can we move around?
@export var can_move : bool = true
## Are we affected by gravity?
@export var has_gravity : bool = true
## Can we press to jump?
@export var can_jump : bool = true
## Can we hold to run?
@export var can_sprint : bool = false
## Can we press to enter freefly mode (noclip)?
@export var can_freefly : bool = false

@export_group("Speeds")
## Look around rotation speed.
@export var look_speed : float = 0.002
## Normal speed.
@export var base_speed : float = 9.0
## Speed of jump.
@export var jump_velocity : float = 8.5
## How fast do we run?
@export var sprint_speed : float = 12.0
## How fast do we freefly?
@export var freefly_speed : float = 25.0

@export_group("Input Actions")
## Name of Input Action to move Left.
@export var input_left : String = "ui_left"
## Name of Input Action to move Right.
@export var input_right : String = "ui_right"
## Name of Input Action to move Forward.
@export var input_forward : String = "ui_up"
## Name of Input Action to move Backward.
@export var input_back : String = "ui_down"
## Name of Input Action to Jump.
@export var input_jump : String = "ui_accept"
## Name of Input Action to Sprint.
@export var input_sprint : String = "sprint"
## Name of Input Action to toggle freefly mode.
@export var input_freefly : String = "freefly"
@export var pumpkin_energy_bar: ProgressBar

var mouse_captured : bool = false
var look_rotation : Vector2
var move_speed : float = 0.0
var freeflying : bool = false

# Pumpkin Energy
var pumpkin_energy: float = 100.0
var max_pumpkin_energy: float = 100.00
var pumpkin_attack_cost: float = 25.0

## IMPORTANT REFERENCES
@onready var head: Node3D = $Head
@onready var collider: CollisionShape3D = $Collider

#sword combat/shield
@onready var sword_holder: Node3D = $Head/Camera3D/sword_holder
@onready var shield_holder: Node3D = $Head/Camera3D/shield_holder
@onready var magic_spawn: Marker3D = $Head/Camera3D/sword_holder/Pumpkin_sword/MagicSpawn
@export var magic_beam: PackedScene
var is_attacking: bool = false
var is_blocking: bool = false
var light_attack_duration: float = 0.20
var heavy_attack_duration: float = 0.70

var sword_default_rotation: Vector3
var shield_default_rotation: Vector3
func _ready() -> void:
	check_input_mappings()
	look_rotation.y = rotation.y
	look_rotation.x = head.rotation.x
	sword_default_rotation = sword_holder.rotation_degrees
	shield_default_rotation = shield_holder.rotation_degrees
func _unhandled_input(event: InputEvent) -> void:
	# Mouse capturing
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not mouse_captured:
				capture_mouse()
				
	if Input.is_key_pressed(KEY_ESCAPE):
		release_mouse()
	
	# Look around
	if mouse_captured and event is InputEventMouseMotion:
		rotate_look(event.relative)
	
	# Combat Input
	if Input.is_action_just_pressed("light_attack"):
		light_attack()

	if Input.is_action_just_pressed("heavy_attack"):
		heavy_attack()
		
	if event.is_action_pressed("magic_attack"):
		magic_attack()
		
	# Toggle freefly mode
	if can_freefly and Input.is_action_just_pressed(input_freefly):
		if not freeflying:
			enable_freefly()
		else:
			disable_freefly()

func _physics_process(delta: float) -> void:
	# If freeflying, handle freefly and nothing else
	if can_freefly and freeflying:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var motion := (head.global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		motion *= freefly_speed * delta
		move_and_collide(motion)
		return
	
	# Apply gravity to velocity
	if has_gravity:
		if not is_on_floor():
			velocity += get_gravity() * delta

	# Apply jumping
	if can_jump:
		if Input.is_action_just_pressed(input_jump) and is_on_floor():
			velocity.y = jump_velocity

	# Modify speed based on sprinting
	if can_sprint and Input.is_action_pressed(input_sprint):
			move_speed = sprint_speed
	else:
		move_speed = base_speed

	# Apply desired movement to velocity
	if can_move:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var move_dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if move_dir:
			velocity.x = move_dir.x * move_speed
			velocity.z = move_dir.z * move_speed
		else:
			velocity.x = move_toward(velocity.x, 0, move_speed)
			velocity.z = move_toward(velocity.z, 0, move_speed)
	else:
		velocity.x = 0
		velocity.y = 0
	
	# Use velocity to actually move
	
	# Shield block
	if Input.is_action_pressed("shield_block"):
		is_blocking = true
		shield_holder.rotation_degrees.x = 18
		shield_holder.rotation_degrees.y = -2
	else:
		is_blocking = false
		shield_holder.rotation_degrees = shield_default_rotation
	move_and_slide()


## Rotate us to look around.
## Base of controller rotates around y (left/right). Head rotates around x (up/down).
## Modifies look_rotation based on rot_input, then resets basis and rotates by look_rotation.
func rotate_look(rot_input : Vector2):
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-85), deg_to_rad(85))
	look_rotation.y -= rot_input.x * look_speed
	transform.basis = Basis()
	rotate_y(look_rotation.y)
	head.transform.basis = Basis()
	head.rotate_x(look_rotation.x)


func enable_freefly():
	collider.disabled = true
	freeflying = true
	velocity = Vector3.ZERO

func disable_freefly():
	collider.disabled = false
	freeflying = false


func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true


func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false


## Checks if some Input Actions haven't been created.
## Disables functionality accordingly.
func check_input_mappings():
	if can_move and not InputMap.has_action(input_left):
		push_error("Movement disabled. No InputAction found for input_left: " + input_left)
		can_move = false
	if can_move and not InputMap.has_action(input_right):
		push_error("Movement disabled. No InputAction found for input_right: " + input_right)
		can_move = false
	if can_move and not InputMap.has_action(input_forward):
		push_error("Movement disabled. No InputAction found for input_forward: " + input_forward)
		can_move = false
	if can_move and not InputMap.has_action(input_back):
		push_error("Movement disabled. No InputAction found for input_back: " + input_back)
		can_move = false
	if can_jump and not InputMap.has_action(input_jump):
		push_error("Jumping disabled. No InputAction found for input_jump: " + input_jump)
		can_jump = false
	if can_sprint and not InputMap.has_action(input_sprint):
		push_error("Sprinting disabled. No InputAction found for input_sprint: " + input_sprint)
		can_sprint = false
	if can_freefly and not InputMap.has_action(input_freefly):
		push_error("Freefly disabled. No InputAction found for input_freefly: " + input_freefly)
		can_freefly = false
		
func light_attack() -> void:
	if is_attacking:
		return
	is_attacking = true
	$SwordSound.play()
	sword_holder.rotation_degrees.x -= 35
	sword_holder.rotation_degrees.y += 25
	sword_holder.rotation_degrees.z += 15
	await get_tree().create_timer(light_attack_duration).timeout
	sword_holder.rotation_degrees = sword_default_rotation
	is_attacking = false

func heavy_attack() -> void:
	if is_attacking:
		return
	is_attacking = true
	$SwordSound.play()
	
	sword_holder.rotation_degrees.x -= 65
	sword_holder.rotation_degrees.y += 25
	sword_holder.rotation_degrees.z += 15
	
	await get_tree().create_timer(heavy_attack_duration).timeout
	sword_holder.rotation_degrees = sword_default_rotation
	is_attacking = false
	
func magic_attack() -> void:
	if is_attacking or is_blocking:
		return
	
	if pumpkin_energy < pumpkin_attack_cost:
		return
		
	pumpkin_energy -= pumpkin_attack_cost
	pumpkin_energy_bar.value = pumpkin_energy
	is_attacking = true
	var original_position = sword_holder.position
	
	# Draw sword back
	$ChargeSound.play()
	$AttackVoice.play()
	sword_holder.position.z += 0.3
	await get_tree().create_timer(1.5).timeout
	
	# Thrust sword forward
	sword_holder.position.z -= 0.6
	sword_holder.rotation_degrees.x -= 65
	$SwordSound.play()
	var beam = magic_beam.instantiate()
	get_tree().current_scene.add_child(beam)
	beam.global_position = magic_spawn.global_position
	beam.global_rotation = $Head/Camera3D.global_rotation
	$BlastSound.play()
	await get_tree().create_timer(0.3).timeout
	
	# Return sword to normal
	sword_holder.rotation_degrees = sword_default_rotation
	sword_holder.position = original_position
	is_attacking = false
