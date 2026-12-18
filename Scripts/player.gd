extends CharacterBody2D

const SPEED = 150.0
const JUMP_VELOCITY = -420.0
const FALL_DEATH_MARGIN := 80.0

var health: int = 3
var _invulnerable: bool = false
var _dead: bool = false

func _ready() -> void:
	add_to_group("player")

	if has_node("VisibleOnScreenNotifier2D"):
		$VisibleOnScreenNotifier2D.screen_exited.connect(_on_screen_exited)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if (Input.is_action_just_pressed("w") or Input.is_action_just_pressed("space")) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if Input.is_action_pressed("a"):
		velocity.x = -SPEED
	elif Input.is_action_pressed("d"):
		velocity.x = SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 10.0 * delta)

	move_and_slide()
	_check_fall_death()

func _check_fall_death() -> void:
	if _dead:
		return

	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return

	var center := cam.get_screen_center_position()
	var view_size := get_viewport_rect().size
	var half_w := view_size.x / 2.0 / cam.zoom.x
	var half_h := view_size.y / 2.0 / cam.zoom.y

	if global_position.y > center.y + half_h + FALL_DEATH_MARGIN:
		die()
		return
	if global_position.x < center.x - half_w - FALL_DEATH_MARGIN:
		die()
		return
	if global_position.x > center.x + half_w + FALL_DEATH_MARGIN:
		die()

func _on_screen_exited() -> void:
	if _dead:
		return

	var cam := get_viewport().get_camera_2d()
	if cam == null:
		die()
		return

	var center := cam.get_screen_center_position()
	var half_h := get_viewport_rect().size.y / 2.0 / cam.zoom.y
	if global_position.y < center.y - half_h:
		return

	die()

func _item_health(amount: int) -> void:
	if _dead or _invulnerable:
		return
	_invulnerable = true
	health -= amount
	print("Здоровье: ", health)

	if health <= 0:
		die()
		return

	velocity.y = -300
	await get_tree().create_timer(1.0).timeout
	_invulnerable = false

func die() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	print("Игрок погиб")
	get_tree().call_deferred("reload_current_scene")
