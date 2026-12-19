extends CharacterBody2D

const SPEED = 150.0
const JUMP_VELOCITY = -420.0
const FALL_DEATH_MARGIN := 80.0
const INVULNERABILITY_TIME := 1.0

var health: int = 3
var _invulnerable: bool = false
var _invulnerable_time: float = 0.0
var _dead: bool = false

@onready var anim = $AnimatedSprite2D
@onready var hearts_ui = get_parent().get_node_or_null("UI/HeartsUI")

func _ready() -> void:
	if hearts_ui:
		hearts_ui.set_health.call_deferred(health)

func _physics_process(delta: float) -> void:
	_update_invulnerability(delta)

	if not is_on_floor():
		velocity += get_gravity() * delta

	if (Input.is_action_just_pressed("w") or Input.is_action_just_pressed("space")) and is_on_floor():
		velocity.y = JUMP_VELOCITY
		anim.play("jump")

	if Input.is_action_pressed("a"):
		velocity.x = -SPEED
		$AnimatedSprite2D.flip_h = true
		if velocity.y == 0:
			anim.play("walk")
	elif Input.is_action_pressed("d"):
		velocity.x = SPEED
		$AnimatedSprite2D.flip_h = false
		if velocity.y == 0:
			anim.play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 10.0 * delta)
		if velocity.y == 0:
			anim.play("worth")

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

func _update_invulnerability(delta: float) -> void:
	if not _invulnerable:
		return
	_invulnerable_time -= delta
	if _invulnerable_time <= 0.0:
		_invulnerable = false

func _item_health(amount: int) -> void:
	if _dead or _invulnerable:
		return
	_invulnerable = true
	_invulnerable_time = INVULNERABILITY_TIME
	anim.play("hurt")
	health -= amount
	print("Здоровье: ", health)
	
	if hearts_ui:
		hearts_ui.set_health(health)

	if health <= 0:
		die()
		return

	velocity.y = -300

func die() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	anim.play("death")
	anim.process_mode = Node.PROCESS_MODE_ALWAYS
	print("Игрок погиб")
	var die_menu: Node = get_parent().get_node_or_null("UI/Die")
	if die_menu != null:
		die_menu.open()
