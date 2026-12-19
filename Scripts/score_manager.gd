extends Node

const SAVE_PATH := "user://highscore.save"

signal score_changed

var current_score: int = 0
var high_score: int = 0

func _ready() -> void:
	load_high_score()

func reset_current() -> void:
	current_score = 0
	score_changed.emit()

func add_point() -> void:
	current_score += 1
	if current_score > high_score:
		high_score = current_score
		save_high_score()
	score_changed.emit()

func save_high_score() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_var(high_score)

func load_high_score() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		high_score = 0
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f:
		var v = f.get_var()
		if v is int:
			high_score = v
