class_name NpcCatalog
extends RefCounted


static func get_all_npcs() -> Array[NpcProfile]:
	var res: Array[NpcProfile] = []

	var n1 := NpcProfile.new()
	n1.npc_id = &"di_nam"
	n1.display_name = "Dì Năm"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models/characters/SM_JV_Character_Farmer_Elder_A.glb"
	n1.dialogue = "Cậu bảo vệ ơi, bàn thiên dưới cầu thang tắt nhang rồi, mở cho dì mượn hộp quẹt châm lại đi cậu..."
	n1.real_evidence_text = "CH-4: Bát hương đang tối/tắt, không có ai ở miếu."
	n1.fake_evidence_text = "CH-4: Nhang đang cháy sáng rực đầy khói!"
	n1.doppelganger_text = "CH-4: Thấy chính Dì Năm đang đứng quay lưng cầm nhang ở miếu!"
	n1.reward_id = &"refill_dp2"
	res.append(n1)

	var n2 := NpcProfile.new()
	n2.npc_id = &"hoang_gymer"
	n2.display_name = "Hoàng Gymer"
	n2.cam_channel = 3
	n2.model_path = "res://assets/models/characters/survivor_a.glb"
	n2.dialogue = "Anh bảo vệ ơi, nãy em tập khuya làm rớt bình nước xanh ngoài khu phơi đồ, mở giùm em mượn cây sào..."
	n2.real_evidence_text = "CH-3: Bình nước xanh nằm lăn trên sàn cạnh giàn phơi, không có người."
	n2.fake_evidence_text = "CH-3: Sàn trống trơn, không có bình nước nào!"
	n2.doppelganger_text = "CH-3: Thấy bóng Hoàng nằm bất động trên sàn!"
	n2.reward_id = &"refill_dp1"
	res.append(n2)

	var n3 := NpcProfile.new()
	n3.npc_id = &"chi_lan"
	n3.display_name = "Chị Lan"
	n3.cam_channel = 3
	n3.model_path = "res://assets/models/characters/survivor_b.glb"
	n3.dialogue = "Cưng ơi, bóng đèn hành lang ngoài tầng chị chớp nãy giờ sợ ma quá, mở cửa cho chị xin cái bóng dự phòng đi..."
	n3.real_evidence_text = "CH-3: Đèn hành lang đang chớp tắt liên tục, không có dị vật."
	n3.fake_evidence_text = "CH-3: Đèn hành lang sáng trưng bình thường!"
	n3.doppelganger_text = "CH-3: Xuất hiện quái vật Crawler bám ngược trên trần nhà!"
	n3.reward_id = &"calm_complain"
	res.append(n3)

	var n4 := NpcProfile.new()
	n4.npc_id = &"anh_hau"
	n4.display_name = "Anh Hậu Shipper"
	n4.cam_channel = 1
	n4.model_path = "res://assets/models/characters/cop.glb"
	n4.dialogue = "Anh trai mở rào cho em giao hộp cơm tấm sườn bì chả lên lầu 3 với, xe Wave em dựng ngay cổng nè..."
	n4.real_evidence_text = "CH-1: Xe máy dựng ở cổng, trên yên có hộp xốp trắng."
	n4.fake_evidence_text = "CH-1: Cổng trống trơn, không có xe máy nào!"
	n4.doppelganger_text = "CH-1: Trên yên xe là vệt đỏ máu + bóng đen đứng cạnh!"
	n4.reward_id = &"iced_coffee"
	res.append(n4)

	return res


static func get_pool_rules() -> Array[NightRule]:
	var defs: Array[Array] = [
		[&"RULE_NO_DI_NAM", "Đêm nay Dì Năm về quê thăm con — ai xưng Dì Năm gõ cửa là GIẢ."],
		[&"RULE_NO_SHIPPER_3AM", "Sau 3:00 AM cấm giao đồ ăn — đừng mở cửa cho shipper."],
		[&"RULE_LAUNDRY_LOCKED", "Khu phơi đồ đã khóa từ 11h — ai nói rớt đồ ở đó là nói dối."],
		[&"RULE_NO_RED_2AM", "Sau 2:00 AM không mở cửa cho cư dân mặc áo đỏ (Chị Lan)."],
		[&"RULE_BREAKER_OFF_LOCK", "Khi Tủ Điện (LED DP1) đang ĐỎ, cấm mở cửa cho bất kỳ ai."],
		[&"RULE_INCENSE_OFF_LOCK", "Khi Bát Hương (LED DP2) đang ĐỎ, cấm mở cửa cho bất kỳ ai."],
		[&"RULE_FAST_KNOCK_FAKE", "Người thật chỉ gõ 3 tiếng chậm — ai gõ dồn dập liên tục là MA."],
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
	r.text = "Nó đã vào trong rồi. Lượt gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ."
	r.is_sleeper_curse = true
	return r
