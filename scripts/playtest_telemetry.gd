extends Node

const SAVE_PATH := "user://playtest_telemetry.json"
const MAX_SHIFTS: int = 40

var output_path: String = SAVE_PATH
var _shift: Dictionary = {}
var _game_state: Node = null


func bind(state: Node, events: Node) -> void:
	_game_state = state
	events.shift_started.connect(_start)
	events.player_mode_changed.connect(_record_mode)
	events.shift_ended.connect(_finish)


func _start(mode: StringName, seed_value: int) -> void:
	_shift = {
		"mode": String(mode), "seed": seed_value, "difficulty": String(_game_state.difficulty),
		"first_stand_sec": null, "first_crt_sec": null,
	}


func _record_mode(mode: StringName) -> void:
	if _shift.is_empty() or not _game_state.shift_active:
		return
	if mode == &"WALKING" and _shift["first_stand_sec"] == null:
		_shift["first_stand_sec"] = _elapsed()
	elif mode == &"CRT_FOCUS" and _shift["first_crt_sec"] == null:
		_shift["first_crt_sec"] = _elapsed()


func _elapsed() -> float:
	return snappedf(float(_game_state.elapsed_real_sec), 0.01)


func _finish(ending_id: StringName, stats: Dictionary) -> void:
	if _shift.is_empty():
		return
	var run: Dictionary = _shift
	_shift = {}
	run["elapsed_sec"] = _elapsed()
	run["ending"] = String(ending_id)
	run["loss_cause"] = null if ending_id == &"dawn_6am" else String(stats.get("reason", stats.get("entity", ending_id)))
	_write_shift.call_deferred(run, stats)


func _write_shift(run: Dictionary, stats: Dictionary) -> void:
	var report: Dictionary = stats.get("door_report", {})
	var total: int = int(report.get("correct", 0)) + int(report.get("incorrect", 0))
	var rejected: int = int(report.get("rejected", 0))
	run["rejected_ratio"] = snappedf(float(rejected) / total, 0.001) if total > 0 else null
	run["rejected_all"] = total > 0 and rejected == total
	run["decisions"] = total
	var history: Array = []
	if FileAccess.file_exists(output_path):
		var previous: Variant = JSON.parse_string(FileAccess.get_file_as_string(output_path))
		if previous is Dictionary and previous.get("shifts") is Array:
			history = previous["shifts"]
	history.append(run)
	if history.size() > MAX_SHIFTS:
		history = history.slice(history.size() - MAX_SHIFTS)
	var temporary: String = output_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("Playtest telemetry could not open its temporary file")
		return
	file.store_string(JSON.stringify({"schema": 1, "shifts": history}, "\t"))
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK or DirAccess.rename_absolute(temporary, output_path) != OK:
		push_warning("Playtest telemetry could not save the shift")
