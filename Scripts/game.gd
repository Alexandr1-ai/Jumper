extends Node2D

const PLATFORM_SCENE_PATH := "res://Scenes/platforms.tscn"
const SCORE_STEP_PX := 50.0

@export var platforms: Node2D
@export var min_y_gap: float = 50.0
@export var max_y_gap: float = 80.0
@export var x_range: float = 60.0
@export var spawn_ahead: float = 500.0
@export var despawn_margin: float = 600.0

var _platform_scene: PackedScene
var _last_spawn_y: float = 100.0
var _last_spawn_x: float = 0.0
var _score_threshold_y: float = 0.0
var _score_started: bool = false

func _ready() -> void:
	randomize()
	ScoreManager.reset_current()

	if platforms == null:
		platforms = get_node_or_null("Platforms")
		if platforms == null:
			push_error("Узел Platforms не найден!")
			return

	_platform_scene = load(PLATFORM_SCENE_PATH)
	if _platform_scene == null:
		push_error("Не удалось загрузить: " + PLATFORM_SCENE_PATH)
		return

	var start := _platform_scene.instantiate()
	start.position = Vector2(0, 100)
	platforms.add_child(start)
	if start.has_method("setup"):
		start.setup(false)

	_last_spawn_y = 100.0
	_last_spawn_x = 0.0
	_score_threshold_y = 0.0
	_score_started = false

	for i in 8:
		spawn_next()

func _process(_delta: float) -> void:
	if platforms == null or _platform_scene == null:
		return

	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return

	var cam_local := platforms.to_local(cam.get_screen_center_position())

	# Начисление очков по подъёму камеры
	if not _score_started:
		_score_started = true
		_score_threshold_y = cam_local.y
	while cam_local.y < _score_threshold_y:
		_score_threshold_y -= SCORE_STEP_PX
		ScoreManager.add_point()

	var threshold := cam_local.y - spawn_ahead
	while _last_spawn_y > threshold:
		spawn_next()

	cleanup(cam_local.y)

func spawn_next() -> void:
	var new_x := clampf(
		_last_spawn_x + randf_range(-x_range, x_range),
		-x_range, x_range
	)
	var new_y := _last_spawn_y - randf_range(min_y_gap, max_y_gap)

	spawn_platform(Vector2(new_x, new_y))
	_last_spawn_x = new_x
	_last_spawn_y = new_y

func spawn_platform(pos: Vector2) -> void:
	var p := _platform_scene.instantiate()
	p.position = pos
	platforms.add_child(p)

	if p.has_method("setup"):
		p.setup(randf() < 0.25)

func cleanup(cam_local_y: float) -> void:
	var despawn_y := cam_local_y + despawn_margin
	for child in platforms.get_children():
		if child is Node2D and child.position.y > despawn_y:
			child.queue_free()
