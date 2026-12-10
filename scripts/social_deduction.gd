class_name SocialDeduction
extends Node

var active_rules: Array[NightRule] = []
var npcs: Array[NpcProfile] = []
var force_next_fake: bool = false

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	npcs = NpcCatalog.get_all_npcs()


func init_night(mode: StringName, seed_val: int) -> void:
	_rng.seed = seed_val
	npcs = NpcCatalog.get_all_npcs()
	active_rules.clear()
	force_next_fake = false

	var pool := NpcCatalog.get_pool_rules()
	var count := 3 if (mode == &"full_moon" or mode == &"endless") else 2
	for _i in range(count):
		if pool.is_empty():
			break
		var idx := _rng.randi_range(0, pool.size() - 1)
		active_rules.append(pool[idx])
		pool.remove_at(idx)


func add_sleeper_curse() -> void:
	force_next_fake = true
	for r in active_rules:
		if r.is_sleeper_curse:
			return
	active_rules.append(NpcCatalog.get_sleeper_rule())


func has_rule(rule_id: StringName) -> bool:
	for r in active_rules:
		if r.rule_id == rule_id:
			return true
	return false


func is_npc_forbidden(npc_id: StringName, hour: float, dp1_on: bool, dp2_on: bool) -> bool:
	if has_rule(&"RULE_BREAKER_OFF_LOCK") and not dp1_on:
		return true
	if has_rule(&"RULE_INCENSE_OFF_LOCK") and not dp2_on:
		return true
	if npc_id == &"di_nam" and has_rule(&"RULE_NO_DI_NAM"):
		return true
	if npc_id == &"anh_hau" and has_rule(&"RULE_NO_SHIPPER_3AM") and hour >= 3.0:
		return true
	if npc_id == &"hoang_gymer" and has_rule(&"RULE_LAUNDRY_LOCKED"):
		return true
	if npc_id == &"chi_lan" and has_rule(&"RULE_NO_RED_2AM") and hour >= 2.0:
		return true
	return false


func generate_case(hour: float, dp1_on: bool, dp2_on: bool, dp2_off_bonus: bool = false) -> Dictionary:
	if npcs.is_empty():
		npcs = NpcCatalog.get_all_npcs()

	var valid_real: Array[NpcProfile] = []
	var forbidden: Array[NpcProfile] = []
	for p in npcs:
		if is_npc_forbidden(p.npc_id, hour, dp1_on, dp2_on):
			forbidden.append(p)
		else:
			valid_real.append(p)

	var mimic_chance := 0.48 + (0.15 if dp2_off_bonus else 0.0)
	var want_real := (_rng.randf() >= mimic_chance) and not force_next_fake and not valid_real.is_empty()
	if force_next_fake:
		force_next_fake = false

	if want_real:
		var chosen := valid_real[_rng.randi_range(0, valid_real.size() - 1)]
		return {
			"npc": chosen,
			"is_real": true,
			"mimic_type": &"",
			"fast_knock": false,
			"evidence_ok": true,
			"doppelganger": false,
			"rule_violated": false,
		}

	var variants: Array[StringName] = [&"wrong_evidence", &"doppelganger"]
	if not forbidden.is_empty():
		variants.append(&"rule_violation")
	var m_type: StringName = variants[_rng.randi_range(0, variants.size() - 1)]
	var chosen_fake: NpcProfile = forbidden[_rng.randi_range(0, forbidden.size() - 1)] if m_type == &"rule_violation" else npcs[_rng.randi_range(0, npcs.size() - 1)]
	var fast_knock := has_rule(&"RULE_FAST_KNOCK_FAKE") and _rng.randf() < 0.35

	return {
		"npc": chosen_fake,
		"is_real": false,
		"mimic_type": m_type,
		"fast_knock": fast_knock,
		"evidence_ok": m_type != &"wrong_evidence",
		"doppelganger": m_type == &"doppelganger",
		"rule_violated": m_type == &"rule_violation" or is_npc_forbidden(chosen_fake.npc_id, hour, dp1_on, dp2_on),
	}


func resolve_decision(case_data: Dictionary, opened: bool, dm: DefenseManager = null) -> void:
	var npc := case_data.get("npc") as NpcProfile
	var is_real := bool(case_data.get("is_real", false))
	var gs := get_node_or_null("/root/GameState")
	var eb := get_node_or_null("/root/EventBus")

	if opened:
		if is_real and npc != null:
			_apply_reward(npc.reward_id, gs, dm)
		elif not is_real and eb != null:
			eb.jumpscare_requested.emit(&"mimic", true)
	else:
		if is_real and gs != null:
			gs.modify_complain(34.0)

	if eb != null and npc != null:
		eb.door_decision_made.emit(opened, is_real, npc.npc_id)


func _apply_reward(reward_id: StringName, gs: Node, dm: DefenseManager) -> void:
	match reward_id:
		&"refill_dp2":
			if dm != null:
				dm.repair_dp(&"dp2")
		&"refill_dp1":
			if dm != null:
				dm.repair_dp(&"dp1")
		&"calm_complain":
			if gs != null:
				gs.modify_complain(-15.0)
				gs.modify_wakefulness(10.0, &"chi_lan")
		&"iced_coffee":
			if gs != null:
				gs.modify_wakefulness(35.0, &"iced_coffee")
				gs.modify_complain(-15.0)
