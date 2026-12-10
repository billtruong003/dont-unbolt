class_name NpcCatalog
extends RefCounted


static func get_all_npcs() -> Array[NpcProfile]:
	var res: Array[NpcProfile] = []

	var n1 := NpcProfile.new()
	n1.npc_id = &"di_nam"
	n1.display_name = "Dì Năm"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb"
	n1.dialogue = "Chú bảo vệ ơi, bàn thiên dưới cầu thang tắt nhang rồi, mở chốt cho dì xin hộp quẹt châm lại đi chú..."
	n1.real_evidence_text = "CH-4: Bát hương đang tối/tắt, không có ai ở miếu."
	n1.fake_evidence_text = "CH-4: Nhang đang cháy sáng rực đầy khói!"
	n1.doppelganger_text = "CH-4: Thấy chính Dì Năm đang đứng quay lưng cầm nhang ở miếu!"
	n1.reward_id = &"refill_dp2"
	res.append(n1)

	var n2 := NpcProfile.new()
	n2.npc_id = &"hoang_gymer"
	n2.display_name = "Hoàng Gymer"
	n2.cam_channel = 3
	n2.model_path = "res://assets/models_v4/npcs_rigged/NPC_02_HoangGymer_Rigged.glb"
	n2.dialogue = "Anh bảo vệ ơi, nãy em tập khuya làm rớt bình shaker xanh ngoài sân phơi đồ, mở giùm em lấy lại với..."
	n2.real_evidence_text = "CH-3: Bình shaker xanh nằm lăn trên sàn cạnh giàn phơi, không có người."
	n2.fake_evidence_text = "CH-3: Sàn trống trơn, không có bình nước nào!"
	n2.doppelganger_text = "CH-3: Thấy bóng Hoàng đứng gục đầu bất động cạnh giàn phơi!"
	n2.reward_id = &"refill_dp1"
	res.append(n2)

	var n3 := NpcProfile.new()
	n3.npc_id = &"chi_lan"
	n3.display_name = "Chị Lan"
	n3.cam_channel = 3
	n3.model_path = "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"
	n3.dialogue = "Chú ơi, bóng đèn khu phơi đồ tầng chị chớp nháy xẹt điện sợ ma quá, mở cửa cho chị xin cái bóng dự phòng đi..."
	n3.real_evidence_text = "CH-3: Đèn hành lang đang chớp tắt liên tục, không có dị vật."
	n3.fake_evidence_text = "CH-3: Đèn hành lang sáng trưng bình thường!"
	n3.doppelganger_text = "CH-3: Xuất hiện quái vật Crawler bám ngược trên trần nhà!"
	n3.reward_id = &"calm_complain"
	res.append(n3)

	var n4 := NpcProfile.new()
	n4.npc_id = &"anh_hau"
	n4.display_name = "Anh Hậu Shipper"
	n4.cam_channel = 1
	n4.model_path = "res://assets/models_v4/npcs_rigged/NPC_04_AnhHauShipper_Rigged.glb"
	n4.dialogue = "Anh trai mở rào cho em giao hộp cơm tấm sườn bì chả lên lầu 3 với, chiếc Dream em dựng ngay cổng nè..."
	n4.real_evidence_text = "CH-1: Xe Dream dựng ở cổng, trên yên có hộp cơm trắng."
	n4.fake_evidence_text = "CH-1: Cổng trống trơn, không có xe máy nào!"
	n4.doppelganger_text = "CH-1: Cạnh xe máy có bóng đen đứng bất động!"
	n4.reward_id = &"iced_coffee"
	res.append(n4)

	return res


static func get_pool_rules() -> Array[NightRule]:
	var defs: Array[Array] = [
		[&"RULE_NO_DI_NAM", "Đêm nay Dì Năm về quê thăm con — ai xưng Dì Năm gõ cửa là GIẢ."],
		[&"RULE_NO_SHIPPER_3AM", "Sau 3:00 AM cấm giao đồ ăn đêm — đừng mở cửa cho shipper."],
		[&"RULE_LAUNDRY_LOCKED", "Sân phơi đồ đã khóa từ 11h đêm — ai nói rớt đồ ở đó là nói dối."],
		[&"RULE_NO_RED_2AM", "Sau 2:00 AM không mở cửa cho cư dân mặc áo đỏ (Chị Lan)."],
		[&"RULE_BREAKER_OFF_LOCK", "Khi đèn báo Tủ Điện (DP1) đang ĐỎ, cấm mở cửa cho bất kỳ ai."],
		[&"RULE_INCENSE_OFF_LOCK", "Khi đèn báo Bát Hương (DP2) đang ĐỎ, cấm mở cửa cho bất kỳ ai."],
		[&"RULE_FAST_KNOCK_FAKE", "Người thật chỉ gõ nhịp vừa — kẻ đập cửa dồn dập liên hồi là GIẢ."],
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
	r.text = "Nó đã lẻn vào lúc mày ngủ. Kẻ gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ."
	r.is_sleeper_curse = true
	return r
