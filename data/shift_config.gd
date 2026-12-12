class_name ShiftConfig
extends Resource

const HOUR_DURATIONS: Array[float] = [300.0, 240.0, 240.0, 240.0, 210.0, 210.0]
const STANDARD_DURATION_SEC: float = 1440.0

enum VerificationStage { HANDOVER, CRT, PHONE, SUBTLE, CLIMAX }

const FIRE_AT_COMPLAINT: float = 100.0
const NOTE_READING_TIME_SCALE := {&"easy": 0.20, &"normal": 0.20, &"hard": 0.50}


static func strikes_to_fire(complain_strike: float) -> int:
	return ceili(FIRE_AT_COMPLAINT / maxf(complain_strike, 1.0))


static func format_difficulty(profile: Dictionary, fmt: String) -> String:
	if profile.is_empty():
		return ""
	return fmt % [
		str(snappedf(float(profile["wake_mult"]), 0.01)),
		int(profile["rule_count"]),
		str(snappedf(float(profile["dp_life_mult"]), 0.01)),
		int(profile["max_events"]),
		strikes_to_fire(float(profile["complain_strike"])),
	]


static func verification_stage_at(hour: float) -> VerificationStage:
	return clampi(floori(hour), VerificationStage.HANDOVER, VerificationStage.CLIMAX) as VerificationStage

@export var shift_duration_sec: float = STANDARD_DURATION_SEC
@export var fast_test_duration_sec: float = 120.0
@export var total_hours: int = 6


func seconds_for_hour(hour: int, fast: bool) -> float:
	if fast:
		return fast_test_duration_sec / float(total_hours)
	if hour < HOUR_DURATIONS.size() and total_hours == HOUR_DURATIONS.size():
		return HOUR_DURATIONS[hour] * shift_duration_sec / STANDARD_DURATION_SEC
	return shift_duration_sec / float(total_hours)

@export var wake_max: float = 100.0
@export var wake_decay_per_min: float = 8.0
@export var wake_decay_4am_per_min: float = 12.0
@export var full_moon_decay_mult: float = 1.25
@export var neg_coord_wake_penalty: float = -20.0
@export var drowned_swipe_wake_penalty: float = -35.0

@export var tea_max_cups: int = 2
@export var tea_start_cups: int = 1
@export var tea_heal_amount: float = 28.0
@export var tea_heal_duration: float = 6.0

@export var cig_start_count: int = 3
@export var cig_heal_amount: float = 45.0
@export var cig_smoke_duration: float = 8.0

@export var complain_max: float = 100.0
@export var complain_ignore_real: float = 34.0

@export var dp1_cycle_min: float = 75.0
@export var dp1_cycle_max: float = 95.0
@export var dp2_cycle_min: float = 85.0
@export var dp2_cycle_max: float = 110.0
@export var dp_repair_hold_sec: float = 2.5
@export var both_dp_down_fatal_sec: float = 25.0
