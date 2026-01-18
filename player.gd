extends CharacterBody3D

var speed
const WALK_SPEED = 5.0
const SPRINT_SPEED = 8.0
const CLIMB_SPEED = 5.0
const JUMP_VELOCITY = 4.8
const SENSITIVITY = 0.004

#bob variables
const BOB_FREQ = 2.4
const BOB_AMP = 0.08
var t_bob = 0.0

#fov variables
const BASE_FOV = 75.0
const FOV_CHANGE = 1.5

#dig variables
@export var voxel_terrain : VoxelTerrain
@onready var voxel_tool : VoxelTool = voxel_terrain.get_voxel_tool()
var l_ready: bool = true
var r_ready: bool = true

#climbing variables
var climb_mode: bool = false
var not_climbing: bool = true
var left_grab
var right_grab
var climb_cooldown: bool = false

#stamina
var stamina = 1000
var stamina_max = 1000
var stamina_regen: bool = true
signal stamina_changed(stamina_value)

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = 9.8

@onready var head = $Head
@onready var camera = $Head/PlayerCamera


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		head.rotate_y(-event.relative.x * SENSITIVITY)
		camera.rotate_x(-event.relative.y * SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))

func _physics_process(delta):
	# Add the gravity.
	if not is_on_floor() and not_climbing:
		velocity.y -= gravity * delta

	# Stamina Regeneration
	if stamina_regen and stamina < stamina_max:
		stamina_change(0.25)

	# Handle Climbing Mode
	if Input.is_action_just_pressed("climb_mode"):
		if climb_mode:
			climb_mode = false
		else:
			print("climb mode!")
			climb_mode = true

	# Handle Jump.
	if Input.is_action_just_pressed("jump") and is_on_floor() and stamina > 0:
		stamina_regen = false
		velocity.y = JUMP_VELOCITY
		stamina_change(-10)
		$"Stamina Regen Timer".start()

	# Handle Sprint.
	if Input.is_action_pressed("sprint") and stamina > 0:
		stamina_regen = false
		speed = SPRINT_SPEED
		stamina_change(-0.5)
		if stamina <= 0:
			Input.action_release("sprint")
			$"Stamina Regen Timer".start()
	else:
		speed = WALK_SPEED
	if Input.is_action_just_released("sprint"):
		$"Stamina Regen Timer".start()

	# Get the input direction and handle the movement/deceleration.
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (head.transform.basis * transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_floor():
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 7.0)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 7.0)
	else:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * 3.0)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * 3.0)
	
	# Head bob
	t_bob += delta * velocity.length() * float(is_on_floor())
	camera.transform.origin = _headbob(t_bob)
	
	#FOV
	var velocity_clamped = clamp(velocity.length(), 0.5, SPRINT_SPEED * 2)
	var target_fov = BASE_FOV + FOV_CHANGE * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	move_and_slide()

	# Handle Player Actions
	# Climbing Mode
	if climb_mode:
		if stamina > 0:
			if Input.is_action_just_pressed("left arm"):
				$"Head/PlayerCamera/Climbing Raycast".force_raycast_update()
				if $"Head/PlayerCamera/Climbing Raycast".is_colliding():
					left_grab = $"Head/PlayerCamera/Climbing Raycast".get_collision_point()
			if Input.is_action_just_pressed("right arm"):
				$"Head/PlayerCamera/Climbing Raycast".force_raycast_update()
				if $"Head/PlayerCamera/Climbing Raycast".is_colliding():
					right_grab = $"Head/PlayerCamera/Climbing Raycast".get_collision_point()
			if Input.is_action_pressed("left arm"):
				not_climbing = false
				stamina_regen = false
				position = position.move_toward(left_grab, CLIMB_SPEED * delta)
				climb_cooldown = true
			if  Input.is_action_pressed("right arm"):
				not_climbing = false
				stamina_regen = false
				position = position.move_toward(right_grab, CLIMB_SPEED * delta)
				climb_cooldown = true
			if Input.is_action_pressed("left arm") or Input.is_action_pressed("right arm"):
				stamina_change(-0.25)
			else:
				not_climbing = true
			if (
				Input.is_action_pressed("left arm") == false 
				and Input.is_action_pressed("right arm") == false
				and climb_cooldown == true
			):
				climb_cooldown = false
				$"Stamina Regen Timer".start()
		else:
			Input.action_release("left arm")
			Input.action_release("right arm")
			if climb_cooldown == true:
				climb_cooldown = false
				$"Stamina Regen Timer".start()
	# Digging Mode
	else:
		if Input.is_action_just_pressed("left arm") and $"Left Cooldown Timer".is_stopped() and stamina > 0:
			stamina_regen = false
			stamina_change(-20)
			$"Left Hit Timer".start()
			$"Left Cooldown Timer".start()
			$"Stamina Regen Timer".start()
		if Input.is_action_just_pressed("right arm") and $"Right Cooldown Timer".is_stopped() and stamina > 0:
			stamina_regen = false
			stamina_change(-20)
			$"Right Hit Timer".start()
			$"Right Cooldown Timer".start()
			$"Stamina Regen Timer".start()

func _headbob(time) -> Vector3:
	var pos = Vector3.ZERO
	pos.y = sin(time * BOB_FREQ) * BOB_AMP
	pos.x = cos(time * BOB_FREQ / 2) * BOB_AMP
	return pos
	
# Change the stamina of the player by "delta" between 0 and stamina maximum
func stamina_change(delta):
	if stamina <= stamina_max and stamina >= 0:
		stamina += delta
	if stamina > stamina_max:
		stamina = stamina_max
	if stamina < 0:
		stamina = 0
	emit_signal("stamina_changed", stamina)

func _on_right_hit_timer_timeout() -> void:
		$Head/PlayerCamera/Raycast.force_raycast_update()
		if $Head/PlayerCamera/Raycast.is_colliding():
			voxel_tool.mode = VoxelTool.MODE_REMOVE
			voxel_tool.do_sphere($Head/PlayerCamera/Raycast.get_collision_point(), 1.25)

func _on_left_hit_timer_timeout() -> void:
		$Head/PlayerCamera/Raycast.force_raycast_update()
		if $Head/PlayerCamera/Raycast.is_colliding():
			voxel_tool.mode = VoxelTool.MODE_REMOVE
			voxel_tool.do_sphere($Head/PlayerCamera/Raycast.get_collision_point(), 1.25)

func _on_stamina_regen_timer_timeout() -> void:
	stamina_regen = true
