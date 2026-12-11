extends Node

## Swap 480 (Valve Spacewar test AppID) to your real Steamworks AppID before shipping!
const STEAM_APP_ID: int = 480
const SAVE_PATH := "user://toadoam_save.cfg"

const ACHIEVEMENTS: Array[StringName] = [
	&"ACH_END_1A",
	&"ACH_END_1B",
	&"ACH_END_1C",
	&"ACH_END_2",
	&"ACH_END_3",
	&"ACH_END_4",
	&"ACH_ALL_ENDINGS",
	&"ACH_ALL_EVIDENCE",
	&"ACH_HARD_CLEAR",
	&"ACH_ENDLESS_12H",
	&"ACH_BANISH_DROWNED",
	&"ACH_ZERO_COMPLAIN",
]

signal achievement_unlocked(ach_id: StringName)

var steam_active: bool = false
var steam_user_name: String = "Offline Guard"
var unlocked_achievements: Array[StringName] = []

var _steam: Object = null


func _ready() -> void:
	_load_local_achievements()
	_init_steam()
	_connect_events()


func _init_steam() -> void:
	if Engine.has_singleton("Steam"):
		_steam = Engine.get_singleton("Steam")
	if _steam == null:
		steam_active = false
		return
	OS.set_environment("SteamAppId", str(STEAM_APP_ID))
	OS.set_environment("SteamGameId", str(STEAM_APP_ID))
	if _steam.has_method("steamInitEx"):
		var res: Variant = _steam.call("steamInitEx", STEAM_APP_ID)
		steam_active = (res is Dictionary and int((res as Dictionary).get("status", 1)) == 0)
	elif _steam.has_method("steamInit"):
		var res2: Variant = _steam.call("steamInit")
		steam_active = bool(res2)
	if steam_active and _steam.has_method("getPersonaName"):
		steam_user_name = str(_steam.call("getPersonaName"))


func _process(_delta: float) -> void:
	if steam_active and _steam != null and _steam.has_method("run_callbacks"):
		_steam.call("run_callbacks")


func _connect_events() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if eb == null:
		return
	eb.shift_ended.connect(_on_shift_ended)
	if eb.has_signal("evidence_collected"):
		eb.evidence_collected.connect(_on_evidence_collected)
	if eb.has_signal("drowned_stunned"):
		eb.drowned_stunned.connect(func() -> void: unlock_achievement(&"ACH_BANISH_DROWNED"))
	if eb.has_signal("hour_changed"):
		eb.hour_changed.connect(_on_hour_changed)


func unlock_achievement(ach_id: StringName) -> bool:
	if not ACHIEVEMENTS.has(ach_id):
		return false
	var is_new := not unlocked_achievements.has(ach_id)
	if is_new:
		unlocked_achievements.append(ach_id)
		_save_local_achievements()
	if steam_active and _steam != null and _steam.has_method("setAchievement"):
		_steam.call("setAchievement", String(ach_id))
		if _steam.has_method("storeStats"):
			_steam.call("storeStats")
	if is_new:
		achievement_unlocked.emit(ach_id)
	return is_new


func is_dlc_owned(dlc_app_id: int) -> bool:
	# Local/free DLC packs use dlc_app_id == 0
	if dlc_app_id <= 0:
		return true
	if steam_active and _steam != null and _steam.has_method("isDLCInstalled"):
		return bool(_steam.call("isDLCInstalled", dlc_app_id))
	return false


func _on_shift_ended(ending_id: StringName, stats: Dictionary) -> void:
	var gs := get_node_or_null("/root/GameState")
	var neg_hits: int = int(stats.get("neg_coord_hits", 0))
	var has_log: bool = bool(stats.get("muddy_log_found", false))
	var code: StringName = gs.resolve_ending_code(ending_id, neg_hits, has_log) if (gs != null and gs.has_method("resolve_ending_code")) else &"3"
	match code:
		&"1A":
			unlock_achievement(&"ACH_END_1A")
		&"1B":
			unlock_achievement(&"ACH_END_1B")
		&"1C":
			unlock_achievement(&"ACH_END_1C")
		&"2":
			unlock_achievement(&"ACH_END_2")
		&"4":
			unlock_achievement(&"ACH_END_4")
		_:
			unlock_achievement(&"ACH_END_3")

	if ending_id == &"dawn_6am":
		if StringName(stats.get("difficulty", &"normal")) == &"hard":
			unlock_achievement(&"ACH_HARD_CLEAR")
		if float(stats.get("complain", 100.0)) <= 0.01:
			unlock_achievement(&"ACH_ZERO_COMPLAIN")
	if gs != null and "unlocked_endings" in gs and gs.unlocked_endings.size() >= 6:
		unlock_achievement(&"ACH_ALL_ENDINGS")


func _on_evidence_collected(_ev_id: StringName, total_collected: int, _run_count: int) -> void:
	if total_collected >= EvidenceCatalog.TOTAL_COUNT:
		unlock_achievement(&"ACH_ALL_EVIDENCE")


func _on_hour_changed(hour: int) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.shift_mode == &"endless" and hour >= 12:
		unlock_achievement(&"ACH_ENDLESS_12H")


func _save_local_achievements() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var strs: PackedStringArray = []
	for a in unlocked_achievements:
		strs.append(String(a))
	cfg.set_value("steam", "achievements", Array(strs))
	cfg.save(SAVE_PATH)


func _load_local_achievements() -> void:
	unlocked_achievements.clear()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var arr: Variant = cfg.get_value("steam", "achievements", [])
		if arr is Array:
			for it in arr:
				var sn := StringName(str(it))
				if ACHIEVEMENTS.has(sn) and not unlocked_achievements.has(sn):
					unlocked_achievements.append(sn)
