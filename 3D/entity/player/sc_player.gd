extends CharacterBody3D

@onready var cam = $Camera3D
@onready var Canvas = $CanvasLayer
@onready var anim = $AnimatedSprite3D # <-- Нода анимации

var SPEED = 7
var cl = false
var cl_k = false

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotation_degrees.y -= event.relative.x * 0.42
		cam.rotation_degrees.x -= event.relative.y * 0.42
		cam.rotation_degrees.x = clamp(cam.rotation_degrees.x, -90.0, 90.0)
	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif event.is_action_pressed("left_click") and not Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta):
	var input_dierection_2D = Input.get_vector("move_left_3d", "move_right_3d", "move_up_3d", "move_down_3d")
	var input_dierection_3D = Vector3(input_dierection_2D.x, 0.0, input_dierection_2D.y)
	var dierection = transform.basis * input_dierection_3D
	
	velocity.x = dierection.x * SPEED
	velocity.z = dierection.z * SPEED
	velocity.y -= 20.0 * delta
	
	if Input.is_action_just_pressed("jump_3d") and is_on_floor():
		velocity.y = 10.0
	elif Input.is_action_just_released("jump_3d") and velocity.y > 0.0:
		velocity.y = 0.0
	
	# --- ЛОГИКА АНИМАЦИЙ ---
	# Проверяем, есть ли ввод с клавиш (двигается ли игрок)
	if input_dierection_2D.length() > 0.1:
		# Определяем преобладающее направление
		if abs(input_dierection_2D.x) > abs(input_dierection_2D.y):
			if input_dierection_2D.x > 0:
				anim.play("move_right")
			else:
				anim.play("move_left")
		else:
			if input_dierection_2D.y > 0:
				anim.play("move_down")
			else:
				anim.play("move_up")
	else:
		# Если стоим на месте — играем idle в последнем направлении
		var current_anim = anim.animation
		if current_anim.begins_with("move_"):
			var dir = current_anim.replace("move_", "")
			anim.play("idle_" + dir)
			
	move_and_slide()
