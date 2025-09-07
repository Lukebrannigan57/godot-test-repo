extends CharacterBody3D
# camera mount code for mouse control, ctrl + drag from scene into code, pretty slick
@onready var camera_mount: Node3D = $camera_mount
# mixamo base > Make Local > drag from scene view into code  vv 
@onready var animation_player: AnimationPlayer = $visual/mixamo_base/AnimationPlayer
@onready var visual: Node3D = $visual
# animations are set to buttons in Project > Project Settings > Input Settings 
var SPEED = 3.0
const JUMP_VELOCITY = 4.5

var walking_speed = 3.0
var running_speed = 5.0
var turn_speed = 6.0  # radians per second
var running = false
# for locking player in place during animations  
var is_locked = false  
@export var sens_horizontal = 0.5
@export var sens_vertical = 0.5


func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
func _input(event):
	if event is InputEventMouseMotion:
		#rotates per mouse movement, -event because reversed
		rotate_y(deg_to_rad(-event.relative.x * sens_horizontal))
		visual.rotate_y(deg_to_rad(event.relative.x * sens_horizontal))
		camera_mount.rotate_x(deg_to_rad(-event.relative.y * sens_vertical))
		
		var min_angle = deg_to_rad(-60) #looking down max
		var max_angle = deg_to_rad(60) #looking down max
		# clamp camera after reaching peak rotation
		camera_mount.rotation.x = clamp(camera_mount.rotation.x, min_angle, max_angle)

		
func _physics_process(delta: float) -> void:
	# unlocks at end of animation
	if !animation_player.is_playing():
		is_locked = false
	if Input.is_action_just_pressed("kick"):
		if animation_player.current_animation != "kick":
			animation_player.play("kick")
			is_locked = true
 	
	if Input.is_action_pressed("run"):
		running = true
		SPEED = running_speed
	else:
		running = false
		SPEED = walking_speed
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	# input directions set in project > Project Settings > Input Map
	#######################################
	# logic updated for smoother movement #
	####################################### 
	var input_dir := Input.get_vector("left", "right", "forward", "back")
	# retreive camera_mount orientation vectors
	# z = forward, x = right, ignore y
	var camera_forward = camera_mount.transform.basis.z
	var camera_right = camera_mount.transform.basis.x
	# zero out y axis from camera_vectors
	camera_forward.y = 0
	camera_right.y = 0
	camera_forward = camera_forward.normalized()
	camera_right = camera_right.normalized()
	# combine input with camera directions to get movement vector
	var move_direction = (camera_forward * input_dir.y) + (camera_right * input_dir.x)
	move_direction = move_direction.normalized()
	# makes turning smooth
	if move_direction.length() > 0:
		#  visual.look_at(global_transform.origin + move_direction, Vector3.UP) old unsmooth animation
		# smooth look transition
		var desired_angle = atan2(-move_direction.x, -move_direction.z)
		var current_angle = visual.rotation.y
		var new_angle = lerp_angle(current_angle, desired_angle, turn_speed * delta)
		visual.rotation.y = new_angle
		velocity.x = move_direction.x * SPEED
		velocity.z = move_direction.z * SPEED
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction: 
		# character will freeze when locked if not in if block

		if !is_locked:
			# set animation blend in animation player > Playback options to prevent abrupt stop/start
			if running:
				if animation_player.current_animation != "running":
					animation_player.play("running")
			else:
				if animation_player.current_animation != "walking":
					animation_player.play("walking")
		# fixes camera when walking
			# visual.look_at(position + direction) removed for making look direction jerky calculated above
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		# character will freeze when locked if not in if block
		if !is_locked:
			if animation_player .current_animation != "idle":
				animation_player.play("idle") 
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)
	if !is_locked:	
		move_and_slide()
