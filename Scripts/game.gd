extends Node2D

const PLATFORM_SCENE_PATH := "res://Scenes/platforms.tscn"
const PLAYER_SCRIPT := preload("res://Scripts/player.gd")
const SCORE_STEP_PX := 50.0

const PLATFORM_LEFT := -9.0
const PLATFORM_RIGHT := 45.0
const PLATFORM_WIDTH := 54.0

const MUSHROOM_OFFSET_X := 36.0
const MUSHROOM_HALF_WIDTH := 6.0
const MUSHROOM_CLEARANCE := 2.0

const PLAYER_LEFT := -12.0
const PLAYER_RIGHT := 10.0

const EDGE_MARGIN := 5.0
const SAFE_MIN_FULL := PLATFORM_LEFT + EDGE_MARGIN + 1.0
const SAFE_MAX_FULL := PLATFORM_RIGHT - EDGE_MARGIN + 1.0
const SAFE_MIN_LEFT_MUSHROOM := MUSHROOM_HALF_WIDTH + MUSHROOM_CLEARANCE - PLAYER_LEFT
const SAFE_MAX_RIGHT_MUSHROOM := MUSHROOM_OFFSET_X - MUSHROOM_HALF_WIDTH - MUSHROOM_CLEARANCE - PLAYER_RIGHT
const SAFE_HALF_FULL := (SAFE_MAX_FULL - SAFE_MIN_FULL) * 0.5
const SAFE_HALF_MUSHROOM := (SAFE_MAX_FULL - SAFE_MIN_LEFT_MUSHROOM) * 0.5

const WAIT_OFFSET_RIGHT := PLATFORM_LEFT - PLAYER_RIGHT - MUSHROOM_CLEARANCE
const WAIT_OFFSET_LEFT := PLATFORM_RIGHT - PLAYER_LEFT + MUSHROOM_CLEARANCE
const SAFE_CENTER_FULL := (SAFE_MIN_FULL + SAFE_MAX_FULL) * 0.5
const CLEAN_OFFSET := -WAIT_OFFSET_RIGHT + SAFE_CENTER_FULL + SAFE_HALF_FULL
const CLEAN_RISE_BUFFER := 3.0

const MIN_HORIZONTAL_GAP := 12.0
const MAX_SHIFT := 100.0
const JUMP_MARGIN := 10.0
const MIN_JUMP_CLEARANCE := 12.0
const PLATFORM_THICKNESS := 16.0
const PLAYER_BODY_TOP := 28.0
const HEAD_CLEARANCE_MIN := 6.0
const FIELD_SIDE_MARGIN := 1.0
const EPS := 0.01

@export var platforms: Node2D
@export var min_y_gap: float = 72.0
@export var max_y_gap: float = 74.0
@export_range(0.0, 1.0, 0.05) var mushroom_chance: float = 0.25
@export var spawn_ahead: float = 500.0
@export var despawn_margin: float = 600.0

var _platform_scene: PackedScene
var _last_platform: Node2D
var _last_x: float = 0.0
var _last_y: float = 100.0
var _last_dir: int = 0
var _last_is_start: bool = true
var _score_threshold_y: float = 0.0
var _score_started: bool = false

var _x_min: float = 0.0
var _x_max: float = 0.0
var _jump_v0: float = 420.0
var _jump_speed: float = 150.0
var _gravity: float = 980.0
var _gap_min: float = 72.0
var _gap_max: float = 74.0
var _mushroom_chance: float = 0.25
var _min_shift: float = 81.0
var _shift_max: float = 100.0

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

	_init_jump_limits()
	_init_field_bounds()

	_last_x = _x_min + _min_shift
	_last_y = 100.0
	_last_dir = 0
	_last_is_start = true
	_score_threshold_y = 0.0
	_score_started = false

	_last_platform = spawn_platform(Vector2(_last_x, _last_y))

	for i in 8:
		spawn_next()

func _process(_delta: float) -> void:
	if platforms == null or _platform_scene == null:
		return

	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return

	var cam_local := platforms.to_local(cam.get_screen_center_position())

	if not _score_started:
		_score_started = true
		_score_threshold_y = cam_local.y
	while cam_local.y < _score_threshold_y:
		_score_threshold_y -= SCORE_STEP_PX
		ScoreManager.add_point()

	var threshold := cam_local.y - spawn_ahead
	while _last_y > threshold and _last_platform != null:
		spawn_next()

	cleanup(cam_local.y)

func _init_jump_limits() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	var gravity_dir: Vector2 = ProjectSettings.get_setting("physics/2d/default_gravity_vector", Vector2.DOWN)
	_gravity *= maxf(gravity_dir.length(), 0.0001)
	if _gravity <= 0.0:
		_gravity = 980.0
	_jump_v0 = absf(float(PLAYER_SCRIPT.JUMP_VELOCITY))
	_jump_speed = float(PLAYER_SCRIPT.SPEED)

	var max_jump_height: float = _jump_v0 * _jump_v0 / (2.0 * _gravity)
	var safe_max_gap: float = maxf(max_jump_height - MIN_JUMP_CLEARANCE, 10.0)
	_gap_max = clampf(max_y_gap, 10.0, safe_max_gap)
	var head_reach: float = _discrete_jump_rise() + PLAYER_BODY_TOP
	var pair_gap_min: float = (head_reach + HEAD_CLEARANCE_MIN + PLATFORM_THICKNESS) * 0.5
	_gap_min = clampf(maxf(min_y_gap, pair_gap_min), 10.0, _gap_max)
	_mushroom_chance = clampf(mushroom_chance, 0.0, 1.0)

	_min_shift = ceilf(maxf(_clean_shift(_gap_max, SAFE_HALF_FULL), PLATFORM_WIDTH + MIN_HORIZONTAL_GAP) + 0.5)
	_shift_max = maxf(MAX_SHIFT, _min_shift)

func _init_field_bounds() -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	var left_local: float = -85.0
	var right_local: float = 85.0
	var origin_x: float = platforms.global_position.x
	if cam != null:
		var view_width: float = get_viewport().get_visible_rect().size.x
		var half_w: float = view_width * 0.5 / maxf(cam.zoom.x, 0.001)
		var limits_valid: bool = cam.limit_right > cam.limit_left and cam.limit_left > -1000000.0 and cam.limit_right < 1000000.0
		if limits_valid and cam.limit_right - cam.limit_left >= half_w * 2.0:
			var center_min: float = cam.limit_left + half_w
			var center_max: float = cam.limit_right - half_w
			left_local = center_max - half_w - origin_x
			right_local = center_min + half_w - origin_x
		else:
			left_local = -half_w
			right_local = half_w
	_x_min = left_local + FIELD_SIDE_MARGIN - PLATFORM_LEFT
	_x_max = right_local - FIELD_SIDE_MARGIN - PLATFORM_RIGHT
	if _x_max - _x_min < _min_shift + EPS:
		_x_min = -_min_shift - 1.0
		_x_max = _min_shift + 1.0

func spawn_next() -> void:
	if _platform_scene == null or _last_platform == null or not is_instance_valid(_last_platform):
		return

	var room_right: float = _x_max - _last_x
	var room_left: float = _last_x - _x_min
	var dir: int = 0
	var room: float = 0.0
	if room_right >= _min_shift - EPS and room_left >= _min_shift - EPS:
		if randf() < 0.5:
			dir = 1
			room = room_right
		else:
			dir = -1
			room = room_left
	elif room_right >= _min_shift - EPS:
		dir = 1
		room = room_right
	elif room_left >= _min_shift - EPS:
		dir = -1
		room = room_left
	else:
		return
	room = maxf(room, _min_shift)
	var shift_hi: float = minf(room, _shift_max)

	var half: float = SAFE_HALF_FULL
	var with_mushroom: bool = false
	var allow_mushroom: bool = not _last_is_start and dir == -_last_dir and _last_dir != 0
	var h_max: float = minf(_gap_max, _max_height_for_room(shift_hi, SAFE_HALF_FULL))
	if allow_mushroom and randf() < _mushroom_chance:
		var mush_h_max: float = minf(_gap_max, _max_height_for_room(shift_hi, SAFE_HALF_MUSHROOM))
		if mush_h_max >= _gap_min - EPS:
			with_mushroom = true
			half = SAFE_HALF_MUSHROOM
			h_max = mush_h_max
	if h_max < _gap_min:
		h_max = _gap_min
	var h: float = randf_range(_gap_min, h_max)

	var shift_lo: float = maxf(_min_shift, _clean_shift(h, half))
	shift_lo = minf(shift_lo, shift_hi)
	var target_x: float = clampf(_last_x + dir * randf_range(shift_lo, shift_hi), _x_min, _x_max)
	if not _can_jump(_last_x, dir, absf(target_x - _last_x), h, with_mushroom):
		target_x = clampf(_last_x + dir * shift_lo, _x_min, _x_max)
	if not _can_jump(_last_x, dir, absf(target_x - _last_x), h, with_mushroom):
		h = _gap_min
		with_mushroom = false
		shift_lo = maxf(_min_shift, _clean_shift(h, SAFE_HALF_FULL))
		shift_lo = minf(shift_lo, shift_hi)
		target_x = clampf(_last_x + dir * shift_lo, _x_min, _x_max)

	var new_y: float = _last_y - h
	var new_platform: Node2D = spawn_platform(Vector2(target_x, new_y))

	if with_mushroom and _last_platform.has_method("setup"):
		_last_platform.setup(true, _last_dir > 0)

	_last_platform = new_platform
	_last_x = target_x
	_last_y = new_y
	_last_dir = dir
	_last_is_start = false

func spawn_platform(pos: Vector2, with_mushrooms: bool = false, mushroom_on_right: bool = false) -> Node2D:
	var p: Node2D = _platform_scene.instantiate()
	p.position = pos
	platforms.add_child(p)
	if p.has_method("setup"):
		p.setup(with_mushrooms, mushroom_on_right)
	return p

func cleanup(cam_local_y: float) -> void:
	var despawn_y := cam_local_y + despawn_margin
	for child in platforms.get_children():
		if child is Node2D and child.position.y > despawn_y:
			child.queue_free()

func _clean_shift(h: float, half: float) -> float:
	return CLEAN_OFFSET - half + _jump_speed * _t_up(h) + CLEAN_RISE_BUFFER

func _discrete_jump_rise() -> float:
	var dt: float = 1.0 / float(maxi(Engine.physics_ticks_per_second, 1))
	var vy: float = -_jump_v0
	var y: float = 0.0
	var max_rise: float = 0.0
	for i in 2000:
		y += vy * dt
		max_rise = maxf(max_rise, -y)
		vy += _gravity * dt
		if vy >= 0.0:
			break
	return max_rise

func _t_up(h: float) -> float:
	var disc: float = _jump_v0 * _jump_v0 - 2.0 * _gravity * h
	if disc <= 0.0:
		return _jump_v0 / _gravity
	return (_jump_v0 - sqrt(disc)) / _gravity

func _t_land(h: float) -> float:
	var disc: float = _jump_v0 * _jump_v0 - 2.0 * _gravity * h
	if disc <= 0.0:
		return _jump_v0 / _gravity
	return (_jump_v0 + sqrt(disc)) / _gravity

func _rise_at(t: float) -> float:
	return _jump_v0 * t - 0.5 * _gravity * t * t

func _max_height_for_room(room: float, half: float) -> float:
	var t_up: float = (room - CLEAN_OFFSET + half - CLEAN_RISE_BUFFER) / _jump_speed
	if t_up <= 0.0:
		return 0.0
	t_up = minf(t_up, _jump_v0 / _gravity)
	return _rise_at(t_up)

func _can_jump(prev_x: float, dir: int, shift: float, h: float, with_mushroom: bool) -> bool:
	if shift <= 0.0 or h <= 0.0:
		return false
	var disc: float = _jump_v0 * _jump_v0 - 2.0 * _gravity * h
	if disc < 0.0:
		return false
	var t_up: float = _t_up(h)
	var t_land: float = _t_land(h)
	var target_x: float = prev_x + dir * shift
	var clean_min: float = SAFE_MIN_FULL
	var clean_max: float = SAFE_MAX_FULL
	if with_mushroom:
		if dir > 0:
			clean_min = SAFE_MIN_LEFT_MUSHROOM
		else:
			clean_max = SAFE_MAX_RIGHT_MUSHROOM

	if dir > 0:
		var from_x: float = prev_x + clean_max
		var wait_line: float = target_x + WAIT_OFFSET_RIGHT
		if from_x > wait_line:
			return false
		var max_x: float = minf(from_x + _jump_speed * t_land, wait_line + _jump_speed * (t_land - t_up))
		if max_x < target_x + SAFE_MIN_FULL + JUMP_MARGIN:
			return false
		var center_x: float = prev_x + (clean_min + clean_max) * 0.5
		return center_x + _jump_speed * t_land >= target_x + SAFE_MIN_FULL + JUMP_MARGIN
	else:
		var from_x: float = prev_x + clean_min
		var wait_line: float = target_x + WAIT_OFFSET_LEFT
		if from_x < wait_line:
			return false
		var min_x: float = maxf(from_x - _jump_speed * t_land, wait_line - _jump_speed * (t_land - t_up))
		if min_x > target_x + SAFE_MAX_FULL - JUMP_MARGIN:
			return false
		var center_x: float = prev_x + (clean_min + clean_max) * 0.5
		return center_x - _jump_speed * t_land <= target_x + SAFE_MAX_FULL - JUMP_MARGIN
