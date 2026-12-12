class_name NpcCatalog
extends RefCounted

const CCTV_CLEAR: Array[StringName] = [&"CCTV_1_CLEAR", &"CCTV_2_CLEAR", &"CCTV_3_CLEAR", &"CCTV_4_CLEAR"]
const CCTV_ODD: Array[StringName] = [&"CCTV_1_ODD", &"CCTV_2_ODD", &"CCTV_3_ODD", &"CCTV_4_ODD"]


static func get_cctv_clue(channel: int, case_data: Dictionary) -> StringName:
	var profile := case_data.get("npc") as NpcProfile
	if profile == null or (channel != 2 and channel != profile.cam_channel):
		return &""
	var clues: Array[StringName] = CCTV_ODD if _feed_shows_anomaly(channel, profile, case_data) else CCTV_CLEAR
	return clues[clampi(channel, 1, 4) - 1]


static func _feed_shows_anomaly(channel: int, profile: NpcProfile, case_data: Dictionary) -> bool:
	if bool(case_data.get("is_real", false)):
		return false
	match StringName(case_data.get("mimic_type", &"")):
		&"ch2_phantom":
			return channel == 2
		&"wrong_evidence":
			return channel == profile.cam_channel
		_:
			return false


static func get_all_npcs() -> Array[NpcProfile]:
	var res: Array[NpcProfile] = []

	var n1 := NpcProfile.new()
	n1.npc_id = &"di_nam"
	n1.display_name = "Dì Năm"
	n1.display_name_en = "Auntie Nam (Rm 102)"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb"
	n1.dialogue_variants = PackedStringArray([
		"Chú ơi, dì Năm dưới phòng 102 đây. Nãy đi ngang gầm cầu thang thấy gió lùa tắt mất bát nhang rồi, chú cho dì mượn hộp quẹt ra thắp lại chút.",
		"Chú bảo vệ còn thức không? Dì Năm ở 102 nè. Ngoài miếu thờ dưới cầu thang tắt hết nhang rồi, cho dì mượn bao diêm chút xíu thôi.",
		"Chú ơi, mở cửa cho dì xin mấy cây nhang với hộp quẹt. Nãy dì đi ngang cầu thang thấy bàn thờ tối om, lạnh lẽo quá.",
	])
	n1.dialogue = n1.dialogue_variants[0]
	n1.dialogue_variants_en = PackedStringArray([
		"Guard, it's Auntie Nam from 102. I just passed the stairwell and saw the draft blew out the incense. Let me borrow your lighter for a minute.",
		"Still awake in there? It's Auntie Nam from 102. The stairwell altar went dark—could I borrow some matches to relight the incense?",
		"Excuse me, could you spare a few incense sticks and a lighter? The altar under the stairs is completely out.",
	])
	n1.real_evidence_text = "CH-4: Bát hương đang tối/tắt, không có ai ở miếu; CH-2 thấy bóng lưng Dì Năm."
	n1.fake_evidence_text = "CH-4: Nhang vẫn đang cháy sáng rực!"
	n1.doppelganger_text = "CH-4: Thấy chính Dì Năm thứ hai vẫn đang đứng khấn ở miếu!"
	n1.reward_id = &"refill_dp2"
	res.append(n1)

	var n2 := NpcProfile.new()
	n2.npc_id = &"hoang_gymer"
	n2.display_name = "Hoàng Gymer"
	n2.display_name_en = "Hoang (Gym Regular)"
	n2.cam_channel = 3
	n2.model_path = "res://assets/models_v4/npcs_rigged/NPC_02_HoangGymer_Rigged.glb"
	n2.dialogue_variants = PackedStringArray([
		"Anh ơi, cho em mượn chìa khóa sân phơi một lát. Hồi tối tập về em làm rớt cái bình nước xanh ngoài đó, quên không lấy.",
		"Anh bảo vệ mở cửa giùm em chút. Bình nước tập của em lăn xuống dưới chân giàn phơi lầu 3, em lên lấy rồi xuống liền.",
		"Anh còn thức không? Cho em mượn chìa khóa lên khu phơi đồ tìm lại bình nước xanh cái, chiều em để quên trên đó.",
	])
	n2.dialogue = n2.dialogue_variants[0]
	n2.dialogue_variants_en = PackedStringArray([
		"Hey, could I borrow the laundry deck key for a minute? I dropped my blue water bottle out there after my workout.",
		"Mind letting me in for a second? My blue gym bottle rolled under the third-floor drying rack and I forgot to grab it.",
		"Still up? I need the key to the laundry deck—left my blue bottle out by the racks earlier.",
	])
	n2.real_evidence_text = "CH-3: Bình shaker xanh nằm rõ dưới sàn cạnh giàn phơi; CH-2 có bóng lưng."
	n2.fake_evidence_text = "CH-3: Sàn sân phơi trống trơn, không có bình shaker nào!"
	n2.doppelganger_text = "CH-3: Có quái vật bám trên trần sân phơi!"
	n2.reward_id = &"refill_dp1"
	res.append(n2)

	var n3 := NpcProfile.new()
	n3.npc_id = &"chi_lan"
	n3.display_name = "Chị Lan"
	n3.display_name_en = "Ms. Lan (Rm 404)"
	n3.cam_channel = 3
	n3.model_path = "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"
	n3.dialogue_variants = PackedStringArray([
		"Em ơi, chị Lan phòng 404 đây. Đèn ngoài sân phơi lầu 3 nãy giờ cứ chớp rồi tắt luôn, chị không thấy đường gom đồ. Trong phòng trực có bóng dự phòng không cho chị xin một cái.",
		"Mở cửa giùm chị với em, chị Lan ở 404 nè. Bóng đèn ngoài khu phơi đồ cứ nhấp nháy mãi, chị sợ chập điện nên xuống báo em hay.",
		"Em bảo vệ ơi, còn trong đó không? Đèn sân phơi lầu 3 chập chờn nãy giờ rồi, em mở cửa chị nói chút việc.",
	])
	n3.dialogue = n3.dialogue_variants[0]
	n3.dialogue_variants_en = PackedStringArray([
		"Hey, it's Lan from 404. The light on the third-floor laundry deck kept flickering and just went out—I can't see to grab my clothes. Do you have a spare bulb?",
		"Please open up, it's Lan from 404. The laundry deck light has been flickering nonstop and I'm worried it's shorting out.",
		"Anyone in the booth? The third-floor laundry light keeps blinking on and off—I came down to let you know.",
	])
	n3.real_evidence_text = "CH-3: Đèn sân phơi đang chớp tắt liên tục thật; CH-2 có bóng lưng áo đỏ."
	n3.fake_evidence_text = "CH-3: Đèn sân phơi vẫn sáng trưng êm ru không hề chớp!"
	n3.doppelganger_text = "CH-3: Quái vật Crawler đang bám ngược trên trần nhà!"
	n3.reward_id = &"calm_complain"
	res.append(n3)

	var n4 := NpcProfile.new()
	n4.npc_id = &"anh_hau"
	n4.display_name = "Anh Hậu Shipper"
	n4.display_name_en = "Hau (Late-Night Delivery)"
	n4.cam_channel = 1
	n4.model_path = "res://assets/models_v4/npcs_rigged/NPC_04_AnhHauShipper_Rigged.glb"
	n4.dialogue_variants = PackedStringArray([
		"Anh ơi, em Hậu đây. Em mang cháo lên cho phòng 204. Anh cho em gửi chiếc Dream ngoài cổng nhà xe một lát nha, em lên giao rồi xuống liền.",
		"Anh bảo vệ ơi, em Hậu mang hộp cơm tấm lên lầu 3. Em để chiếc Dream sát cổng nhà xe một chút rồi em ra ngay, anh mở cửa giùm em với.",
		"Anh ơi mở cửa cho em Hậu chút nha, khách trên lầu gọi đồ ăn khuya. Xe em dựng tạm ngoài cổng nhà xe thôi, lên xong em xuống liền.",
	])
	n4.dialogue = n4.dialogue_variants[0]
	n4.dialogue_variants_en = PackedStringArray([
		"Hey, it's Hau. I've got a bowl of porridge for room 204. Mind if I leave my Dream by the garage gate for a minute? I'll be right back down.",
		"Evening, it's Hau with a late rice box for the third floor. I left my bike right outside the garage gate—could you let me in real quick?",
		"Hey, could you open the door for Hau? Got a late supper drop upstairs. I'll only leave my motorbike by the gate for a couple minutes.",
	])
	n4.real_evidence_text = "CH-1: Xe Dream dựng ở cổng có hộp đồ ăn trắng trên yên."
	n4.fake_evidence_text = "CH-1: Cổng sắt nhà xe trống không, không có chiếc xe máy nào!"
	n4.doppelganger_text = "CH-1: Có bóng đen đứng sừng sững sát cạnh xe máy!"
	n4.reward_id = &"iced_coffee"
	res.append(n4)

	var n5 := NpcProfile.new()
	n5.npc_id = &"chu_tu"
	n5.display_name = "Chú Tư Xe Ôm"
	n5.display_name_en = "Uncle Tu (Moto-Taxi)"
	n5.cam_channel = 1
	n5.model_path = "res://assets/models_v4/npcs_rigged/NPC_05_ChuTuXeOm_Rigged.glb"
	n5.dialogue_variants = PackedStringArray([
		"Chú em ơi, chú Tư chạy cuốc cuối mới về. Chú để tạm chiếc Dream ngoài cổng nhà xe, mở cửa cho chú vô gửi bình ắc-quy sạc nhờ tới sáng với.",
		"Mở cửa giùm chú Tư chút đi chú em, ngoài này mưa lạnh quá. Chú dựng xe sát cổng nhà xe rồi, vô xin ngụm nước ấm thôi.",
		"Cậu bảo vệ còn thức không? Chú Tư đầu hẻm mới chạy về tới, cho chú gửi xe ngoài cổng một lát vô tránh gió chút.",
	])
	n5.dialogue = n5.dialogue_variants[0]
	n5.dialogue_variants_en = PackedStringArray([
		"Kid, it's Uncle Tu—just finished my last fare. Left my Dream by the garage gate, mind letting me plug my battery in until morning?",
		"Open up for Uncle Tu, will you? It's freezing out in this rain. Parked my bike by the gate, just came in for a cup of warm water.",
		"Still awake in there? Uncle Tu from the alley corner. Left my motorbike by the garage gate—mind if I step out of the wind for a minute?",
	])
	n5.real_evidence_text = "CH-1: Chiếc xe Dream của Chú Tư đang đậu ngay cổng sắt."
	n5.fake_evidence_text = "CH-1: Ngoài cổng sắt trống trơn không thấy xe Dream của Chú Tư!"
	n5.doppelganger_text = "CH-1: Có bóng đen dị thường đứng cạnh xe ngoài cổng!"
	n5.reward_id = &"ginger_tea_dp1"
	res.append(n5)

	var n6 := NpcProfile.new()
	n6.npc_id = &"em_minh"
	n6.display_name = "Em Minh Sinh Viên"
	n6.display_name_en = "Minh (Room 308 Student)"
	n6.cam_channel = 3
	n6.model_path = "res://assets/models_v4/npcs_rigged/NPC_06_EmMinhSinhVien_Rigged.glb"
	n6.dialogue_variants = PackedStringArray([
		"Anh ơi, em Minh phòng 308 ạ. Hồi chiều em phơi đồ mà để quên bình nước xanh ngoài sân phơi, anh cho em mượn chìa khóa lên lấy chút nhé.",
		"Anh bảo vệ mở cửa giùm em với, em ngồi học khuya khát nước mà bình nước lại bỏ quên dưới giàn phơi đồ mất rồi.",
		"Chú ơi, cho con mượn chìa khóa lên sân phơi gom đồ với lấy cái bình nước con để quên hồi tối ạ.",
	])
	n6.dialogue = n6.dialogue_variants[0]
	n6.dialogue_variants_en = PackedStringArray([
		"Excuse me, it's Minh from 308. I left my blue water bottle out on the laundry deck this afternoon—could I borrow the key for a second?",
		"Sorry to bother you, I'm up studying and realized I left my water bottle under the drying rack. Could you lend me the key?",
		"Sir, could I borrow the laundry deck key? I forgot my clothes and my water bottle out there earlier tonight.",
	])
	n6.real_evidence_text = "CH-3: Có bình nước nằm dưới sàn cạnh giàn phơi đồ, trần nhà bình thường."
	n6.fake_evidence_text = "CH-3: Sàn sân phơi sạch trơn không hề có bình nước nào!"
	n6.doppelganger_text = "CH-3: Thấy quái vật bám ngược trên trần sân phơi!"
	n6.reward_id = &"thermos_topup"
	res.append(n6)

	var n7 := NpcProfile.new()
	n7.npc_id = &"sv_bach_khoa"
	n7.display_name = "Nam SV Bách Khoa"
	n7.display_name_en = "Nam (Polytech Student)"
	n7.cam_channel = 4
	n7.model_path = "res://assets/models_v4/npcs_rigged/NPC_07_SinhVienBachKhoa_Rigged.glb"
	n7.dialogue_variants = PackedStringArray([
		"Anh ơi, em Nam ở lầu 2 mới đi làm đồ án về. Nãy đi ngang gầm cầu thang thấy bát nhang tắt hết rồi, em xuống báo anh hay.",
		"Anh bảo vệ cho em mượn cây tua-vít chút được không? Tiện em báo luôn, bàn thờ dưới cầu thang nãy em đi qua thấy tắt hết nhang rồi.",
		"Anh còn thức không? Gió ngoài cầu thang thổi tắt hết nhang ở bàn thờ rồi, anh có bận không để em phụ ra thắp lại.",
	])
	n7.dialogue = n7.dialogue_variants[0]
	n7.dialogue_variants_en = PackedStringArray([
		"Hey, it's Nam from the second floor, just got back from the lab. Passed the stairwell on the way up and saw the incense had gone out.",
		"Mind if I borrow a screwdriver for a minute? Also, just letting you know the incense at the stairwell altar is out.",
		"Still awake? The draft in the stairwell blew out the incense at the altar—I can help relight it if you're busy.",
	])
	n7.real_evidence_text = "CH-4: Bát hương miếu thờ đang tắt lửa đúng như lời báo, không có bóng lạ."
	n7.fake_evidence_text = "CH-4: Lửa nhang trên bàn thờ vẫn đang đỏ rực!"
	n7.doppelganger_text = "CH-4: Có một bóng người đứng bất động quay lưng ngay trước bàn thờ!"
	n7.reward_id = &"tuner_grounding"
	res.append(n7)

	return res


static func get_pool_rules() -> Array[NightRule]:
	var defs: Array[Array] = [
		[&"RULE_NO_DI_NAM", "Đêm nay Dì Năm về quê thăm con — ai xưng Dì Năm gõ cửa là GIẢ."],
		[&"RULE_NO_SHIPPER_3AM", "Sau 3:00 AM cấm giao đồ ăn hay xe ôm vào cổng — đừng mở cho Anh Hậu / Chú Tư."],
		[&"RULE_LAUNDRY_LOCKED", "Sân phơi đồ đã niêm phong khóa từ 11h đêm — ai hỏi lấy đồ sân phơi là GIẢ."],
		[&"RULE_NO_RED_2AM", "Sau 2:00 AM không mở cửa cho phụ nữ mặc áo đỏ (Chị Lan)."],
		[&"RULE_BREAKER_OFF_LOCK", "Khi đèn báo Tủ Điện (DP1) đang ĐỎ, cấm mở cửa cho bất kỳ ai."],
		[&"RULE_INCENSE_OFF_LOCK", "Khi đèn báo Bát Hương (DP2) đang ĐỎ, cấm mở cửa cho bất kỳ ai."],
		[&"RULE_FAST_KNOCK_FAKE", "Người thật chỉ gõ nhịp vừa — kẻ đập cửa dồn dập liên hồi là GIẢ."],
		[&"RULE_CH2_SHADOW", "Luôn liếc kênh CH-2 (Hành Lang): kẻ gõ cửa mà KHÔNG hiện bóng trên CH-2 là MA."],
	]
	var out: Array[NightRule] = []
	for d in defs:
		var r := NightRule.new()
		r.rule_id = d[0]
		if LocStoryData.STRINGS.has(r.rule_id):
			var entry: Dictionary = LocStoryData.STRINGS[r.rule_id]
			var is_en := false
			var ml := Engine.get_main_loop() as SceneTree
			if ml != null and ml.root != null:
				var loc := ml.root.get_node_or_null("Loc")
				if loc != null and loc.has_method("is_en"):
					is_en = bool(loc.is_en())
			r.text = str(entry.get(&"en" if is_en else &"vi", d[1]))
		else:
			r.text = d[1]
		out.append(r)
	return out


static func get_sleeper_rule() -> NightRule:
	var r := NightRule.new()
	r.rule_id = &"RULE_SLEEPER_CURSE"
	var entry: Dictionary = LocStoryData.STRINGS.get(&"RULE_SLEEPER_CURSE", {})
	var is_en := false
	var ml := Engine.get_main_loop() as SceneTree
	if ml != null and ml.root != null:
		var loc := ml.root.get_node_or_null("Loc")
		if loc != null and loc.has_method("is_en"):
			is_en = bool(loc.is_en())
	r.text = str(entry.get(&"en" if is_en else &"vi", "Nó đã lẻn vào lúc mày ngủ. Kẻ gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ."))
	r.is_sleeper_curse = true
	return r
