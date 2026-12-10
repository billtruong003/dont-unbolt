class_name NpcCatalog
extends RefCounted


static func get_all_npcs() -> Array[NpcProfile]:
	var res: Array[NpcProfile] = []

	var n1 := NpcProfile.new()
	n1.npc_id = &"di_nam"
	n1.display_name = "Di Nam"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models/characters/SM_JV_Character_Farmer_Elder_A.glb"
	n1.dialogue = "Cau bao ve oi, ban thien duoi cau thang tat nhang roi, mo cho di muon hop quet cham lai di cau..."
	n1.real_evidence_text = "CH-4: Bat huong dang toi/tat, khong co ai o mieu."
	n1.fake_evidence_text = "CH-4: Nhang dang chay sang ruc day khoi!"
	n1.doppelganger_text = "CH-4: Thay chinh Di Nam dang dung quay lung cam nhang o mieu!"
	n1.reward_id = &"refill_dp2"
	res.append(n1)

	var n2 := NpcProfile.new()
	n2.npc_id = &"hoang_gymer"
	n2.display_name = "Hoang Gymer"
	n2.cam_channel = 3
	n2.model_path = "res://assets/models/characters/survivor_a.glb"
	n2.dialogue = "Anh bao ve oi, nay em tap khuya lam rot binh nuoc xanh ngoai khu phoi do, mo gium em muon cay sao..."
	n2.real_evidence_text = "CH-3: Binh nuoc xanh nam lan tren san canh gian phoi, khong co nguoi."
	n2.fake_evidence_text = "CH-3: San trong tron, khong co binh nuoc nao!"
	n2.doppelganger_text = "CH-3: Thay bong Hoang nam bat dong tren san!"
	n2.reward_id = &"refill_dp1"
	res.append(n2)

	var n3 := NpcProfile.new()
	n3.npc_id = &"chi_lan"
	n3.display_name = "Chi Lan"
	n3.cam_channel = 3
	n3.model_path = "res://assets/models/characters/survivor_b.glb"
	n3.dialogue = "Cung oi, bong den hanh lang ngoai tang chi chop nay gio so ma qua, mo cua cho chi xin cai bong du phong di..."
	n3.real_evidence_text = "CH-3: Den hanh lang dang chop tat lien tuc, khong co di vat."
	n3.fake_evidence_text = "CH-3: Den hanh lang sang trung binh thuong!"
	n3.doppelganger_text = "CH-3: Xuat hien quai vat crawler bam nguoc tren tran nha!"
	n3.reward_id = &"calm_complain"
	res.append(n3)

	var n4 := NpcProfile.new()
	n4.npc_id = &"anh_hau"
	n4.display_name = "Anh Hau Shipper"
	n4.cam_channel = 1
	n4.model_path = "res://assets/models/characters/cop.glb"
	n4.dialogue = "Anh trai mo rao cho em giao hop com tam suon bi cha len lau 3 voi, xe Wave em dung ngay cong ne..."
	n4.real_evidence_text = "CH-1: Xe may dung o cong, tren yen co hop xop trang."
	n4.fake_evidence_text = "CH-1: Cong trong tron, khong co xe may nao!"
	n4.doppelganger_text = "CH-1: Tren yen xe la vet do mau + bong den dung canh!"
	n4.reward_id = &"iced_coffee"
	res.append(n4)

	return res


static func get_pool_rules() -> Array[NightRule]:
	var defs: Array[Array] = [
		[&"RULE_NO_DI_NAM", "Dem nay Di Nam ve que tham con - ai xung Di Nam go cua la GIA."],
		[&"RULE_NO_SHIPPER_3AM", "Sau 3:00 AM cam giao do an - dung mo cua cho shipper."],
		[&"RULE_LAUNDRY_LOCKED", "Khu phoi do da khoa tu 11h - ai noi rot do o do la noi doi."],
		[&"RULE_NO_RED_2AM", "Sau 2:00 AM khong mo cua cho cu dan ao do (Chi Lan)."],
		[&"RULE_BREAKER_OFF_LOCK", "Khi Tu Dien (LED #1) dang DO, cam mo cua cho bat ky ai."],
		[&"RULE_INCENSE_OFF_LOCK", "Khi Bat Huong (LED #2) dang DO, cam mo cua cho bat ky ai."],
		[&"RULE_FAST_KNOCK_FAKE", "Nguoi that chi go 3 tieng cham - ai go don dap lien tuc la MA."],
	]
	var out: Array[NightRule] = []
	for d in defs:
		var r := NightRule.new()
		r.rule_id = d[0]
		r.text = d[1]
		out.append(r)
	return out


static func get_sleeper_rule() -> NightRule:
	var r := NightRule.new()
	r.rule_id = &"RULE_SLEEPER_CURSE"
	r.text = "No da vao trong roi. Luot go cua tiep theo CHAC CHAN LA GIA."
	r.is_sleeper_curse = true
	return r
