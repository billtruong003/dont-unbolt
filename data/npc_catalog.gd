class_name NpcCatalog
extends RefCounted

const CCTV_CLEAR: Array[StringName] = [&"CCTV_1_CLEAR", &"CCTV_2_CLEAR", &"CCTV_3_CLEAR", &"CCTV_4_CLEAR"]
const CCTV_ODD: Array[StringName] = [&"CCTV_1_ODD", &"CCTV_2_ODD", &"CCTV_3_ODD", &"CCTV_4_ODD"]


static func get_cctv_clue(channel: int, case_data: Dictionary) -> StringName:
	var profile := case_data.get("npc") as NpcProfile
	if profile == null or (channel != 2 and channel != profile.cam_channel):
		return &""
	var odd: bool = _feed_shows_anomaly(channel, profile, case_data)
	if channel == 3 and profile.npc_id == &"chi_lan":
		return &"CCTV_3_LIGHT_ODD" if odd else &"CCTV_3_LIGHT_CLEAR"
	var clues: Array[StringName] = CCTV_ODD if odd else CCTV_CLEAR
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
	n1.display_name_en = "Auntie Nam"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb"
	n1.dialogue_variants = PackedStringArray([
		"Chú ơi, dì Năm phòng 102 đây con. Nãy qua miếu, dì thấy bát nhang tắt ngóm. Con cho dì mượn hộp quẹt nghen.",
		"Còn thức hả con? Dì Năm ở 102 đây. Ngoài miếu dưới cầu thang chẳng còn cây nhang nào đỏ. Có bao diêm cho dì mượn chút nghen.",
		"Con ơi, cho dì xin mấy cây nhang với cái hộp quẹt. Dì vừa qua cầu thang, chỗ bàn thờ tối om, gió lạnh quá.",
	])
	n1.dialogue = n1.dialogue_variants[0]
	n1.dialogue_variants_en = PackedStringArray([
		"Still up, dear? It's Auntie Nam from 102. The incense at the shrine went out when I passed. Could I borrow your lighter?",
		"Are you awake in there? Auntie Nam from 102. There's not a spark left in the incense under the stairs. Could I borrow a box of matches?",
		"Could you spare a few sticks of incense and a lighter, dear? I just passed the stairs. The altar's dark, and there's such a cold draft.",
	])
	n1.real_evidence_text = "CH-4: Bát hương đang tối/tắt, không có ai ở miếu; CH-2 thấy bóng lưng Dì Năm."
	n1.fake_evidence_text = "CH-4: Nhang vẫn đang cháy sáng rực!"
	n1.doppelganger_text = "CH-4: Thấy chính Dì Năm thứ hai vẫn đang đứng khấn ở miếu!"
	n1.reward_id = &"refill_dp2"
	res.append(n1)

	var n2 := NpcProfile.new()
	n2.npc_id = &"hoang_gymer"
	n2.display_name = "Hoàng"
	n2.display_name_en = "Hoang"
	n2.cam_channel = 3
	n2.model_path = "res://assets/models_v4/npcs_rigged/NPC_02_HoangGymer_Rigged.glb"
	n2.dialogue_variants = PackedStringArray([
		"Anh ơi, cho em mượn chìa khóa sân phơi chút. Tập về em đánh rớt cái bình nước xanh trên đó, giờ mới nhớ.",
		"Anh mở giùm em đi. Cái bình nước xanh lăn tọt xuống chân giàn phơi lầu 3. Em chạy lên lấy rồi xuống liền.",
		"Anh còn thức hả? Cho em mượn chìa khóa sân phơi. Cái bình xanh em để quên trên đó từ chiều.",
	])
	n2.dialogue = n2.dialogue_variants[0]
	n2.dialogue_variants_en = PackedStringArray([
		"Hey, can I borrow the key to the drying yard? I dropped my blue water bottle out there after my workout. Only just remembered.",
		"Mind letting me in? My blue bottle rolled right under the drying rack on the third floor. I'll be up and back in a minute.",
		"Still awake? Could I borrow the drying yard key? I left my blue bottle out there this afternoon.",
	])
	n2.real_evidence_text = "CH-3: Bình nước xanh nằm rõ dưới sàn cạnh giàn phơi; CH-2 có bóng lưng."
	n2.fake_evidence_text = "CH-3: Sàn sân phơi trống trơn, không có bình nước nào!"
	n2.doppelganger_text = "CH-3: Có quái vật bám trên trần sân phơi!"
	n2.reward_id = &"refill_dp1"
	res.append(n2)

	var n3 := NpcProfile.new()
	n3.npc_id = &"chi_lan"
	n3.display_name = "Chị Lan"
	n3.display_name_en = "Lan"
	n3.cam_channel = 3
	n3.model_path = "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"
	n3.dialogue_variants = PackedStringArray([
		"Em ơi, chị Lan 404 đây. Đèn sân phơi lầu 3 chớp mấy cái rồi tắt. Đồ chị còn trên đó, tối vậy chị không dám lên. Em có bóng nào thay được không?",
		"Mở hé cho chị với, Lan ở 404 nè. Cái đèn ngoài sân phơi chớp hoài. Chị sợ dây điện chập, ở trên ấy còn đồ ướt.",
		"Em có trong đó không? Đèn sân phơi lầu 3 cứ sáng lên rồi tắt. Chị xuống nói em hay, chứ đứng ở trên đó một mình chị sợ.",
	])
	n3.dialogue = n3.dialogue_variants[0]
	n3.dialogue_variants_en = PackedStringArray([
		"It's Lan from 404. The light in the third-floor drying yard flickered and went out. My clothes are still up there. Any chance you have a spare bulb?",
		"Could you open up a crack? It's Lan from 404. The light on the drying yard keeps flickering. I'm worried the wiring might short. There's still wet laundry up there.",
		"Are you in there? The light in the third-floor drying yard keeps going on and off. I came down to tell you. I don't want to stand up there alone.",
	])
	n3.real_evidence_text = "CH-3: Đèn sân phơi đang chớp tắt liên tục thật; CH-2 có bóng lưng áo đỏ."
	n3.fake_evidence_text = "CH-3: Đèn sân phơi vẫn sáng trưng êm ru không hề chớp!"
	n3.doppelganger_text = "CH-3: Quái vật Crawler đang bám ngược trên trần nhà!"
	n3.reward_id = &"calm_complain"
	res.append(n3)

	var n4 := NpcProfile.new()
	n4.npc_id = &"anh_hau"
	n4.display_name = "Hậu"
	n4.display_name_en = "Hau"
	n4.cam_channel = 1
	n4.model_path = "res://assets/models_v4/npcs_rigged/NPC_04_AnhHauShipper_Rigged.glb"
	n4.dialogue_variants = PackedStringArray([
		"Anh ơi, Hậu đây. Cháo phòng 204, còn nóng. Chiếc Dream em dựng ngoài cổng nhà xe, giao xong em xuống liền nha anh.",
		"Anh mở giùm em. Cơm tấm lầu 3. Chiếc Dream em để sát cổng nhà xe, chút em dắt đi ngay.",
		"Anh ơi, Hậu nè. Trên lầu gọi đồ ăn khuya. Xe em dựng tạm ngoài cổng nhà xe. Em lên một chút thôi.",
	])
	n4.dialogue = n4.dialogue_variants[0]
	n4.dialogue_variants_en = PackedStringArray([
		"Hey, it's Hau. Rice porridge for room 204, still hot. My Dream's by the garage gate. I'll be right back down.",
		"Could you let me in? Broken rice for the third floor. My Dream's right by the garage gate. I'll move it as soon as I'm done.",
		"Hey, Hau here. Late food order upstairs. My bike's outside the garage gate. I'll only be a minute.",
	])
	n4.real_evidence_text = "CH-1: Xe Dream dựng ở cổng có hộp đồ ăn trắng trên yên."
	n4.fake_evidence_text = "CH-1: Cổng sắt nhà xe trống không, không có chiếc xe máy nào!"
	n4.doppelganger_text = "CH-1: Có bóng đen đứng sừng sững sát cạnh xe máy!"
	n4.reward_id = &"iced_coffee"
	res.append(n4)

	var n5 := NpcProfile.new()
	n5.npc_id = &"chu_tu"
	n5.display_name = "Chú Tư"
	n5.display_name_en = "Uncle Tu"
	n5.cam_channel = 1
	n5.model_path = "res://assets/models_v4/npcs_rigged/NPC_05_ChuTuXeOm_Rigged.glb"
	n5.dialogue_variants = PackedStringArray([
		"Chú em ơi, Tư đây. Chú chạy hết cuốc rồi. Chiếc Dream để ngoài cổng nhà xe đó. Cho chú cắm nhờ cái bình ắc quy tới sáng nghen.",
		"Cho chú Tư vô nhờ chút, chú em. Mưa táp vô cổ lạnh quá. Xe chú dựng sát cổng nhà xe rồi. Có miếng nước ấm thì tốt.",
		"Chú em còn thức hông? Chú Tư đầu hẻm mới về tới. Xe chú ngoài cổng nhà xe. Cho chú vô đứng tránh gió một lát.",
	])
	n5.dialogue = n5.dialogue_variants[0]
	n5.dialogue_variants_en = PackedStringArray([
		"Hey, it's Uncle Tu. Last fare's done. My Dream's outside the garage gate. Could I leave the battery on charge till morning?",
		"Let me in a minute, would you? This rain's getting down my collar. My bike's by the garage gate. A little warm water would go down well.",
		"Still awake, son? It's Uncle Tu from the alley. I've left my bike by the garage gate. Can I get out of the wind a minute?",
	])
	n5.real_evidence_text = "CH-1: Chiếc xe Dream của Chú Tư đang đậu ngay cổng sắt."
	n5.fake_evidence_text = "CH-1: Ngoài cổng sắt trống trơn không thấy xe Dream của Chú Tư!"
	n5.doppelganger_text = "CH-1: Có bóng đen dị thường đứng cạnh xe ngoài cổng!"
	n5.reward_id = &"ginger_tea_dp1"
	res.append(n5)

	var n6 := NpcProfile.new()
	n6.npc_id = &"em_minh"
	n6.display_name = "Minh"
	n6.display_name_en = "Minh"
	n6.cam_channel = 3
	n6.model_path = "res://assets/models_v4/npcs_rigged/NPC_06_EmMinhSinhVien_Rigged.glb"
	n6.dialogue_variants = PackedStringArray([
		"Dạ anh ơi, em Minh phòng 308. Hồi chiều phơi đồ em bỏ quên cái bình nước xanh. Anh cho em mượn chìa khóa sân phơi một lát được không ạ?",
		"Dạ, em làm phiền anh chút. Em học khuya mới nhớ cái bình nước còn dưới giàn phơi. Anh cho em mượn chìa khóa với ạ.",
		"Dạ chú ơi, con để đồ với cái bình nước ngoài sân phơi từ hồi tối. Chú cho con mượn chìa khóa một lát được không ạ?",
	])
	n6.dialogue = n6.dialogue_variants[0]
	n6.dialogue_variants_en = PackedStringArray([
		"Excuse me, I'm Minh from 308. I left my blue water bottle in the drying yard this afternoon. May I borrow the key for a minute?",
		"Sorry to bother you. I was up studying and remembered my water bottle's still under the rack. May I borrow the key?",
		"Excuse me, sir. I left my laundry and my water bottle out in the drying yard earlier. Could I borrow the key, please?",
	])
	n6.real_evidence_text = "CH-3: Có bình nước nằm dưới sàn cạnh giàn phơi đồ, trần nhà bình thường."
	n6.fake_evidence_text = "CH-3: Sàn sân phơi sạch trơn không hề có bình nước nào!"
	n6.doppelganger_text = "CH-3: Thấy quái vật bám ngược trên trần sân phơi!"
	n6.reward_id = &"thermos_topup"
	res.append(n6)

	var n7 := NpcProfile.new()
	n7.npc_id = &"sv_bach_khoa"
	n7.display_name = "Nam"
	n7.display_name_en = "Nam"
	n7.cam_channel = 4
	n7.model_path = "res://assets/models_v4/npcs_rigged/NPC_07_SinhVienBachKhoa_Rigged.glb"
	n7.dialogue_variants = PackedStringArray([
		"Anh ơi, em Nam lầu 2. Em mới làm đồ án về. Đi ngang cầu thang thấy bát nhang tắt hết. Chỗ đó có gió lùa thường vậy hả anh?",
		"Anh có cây tua vít cho em mượn chút được không? À, hồi nãy em đi ngang cầu thang thấy nhang ở bàn thờ tắt hết rồi.",
		"Anh còn thức không? Chỗ bàn thờ dưới cầu thang nhang tắt hết rồi. Anh bận thì để em ra thắp lại nha?",
	])
	n7.dialogue = n7.dialogue_variants[0]
	n7.dialogue_variants_en = PackedStringArray([
		"Hi, Nam from the second floor. I just got back from working on my project. The incense was out when I passed the stairs. Is there always a draft there?",
		"Could I borrow a screwdriver for a minute? Oh, and I noticed the altar incense had all gone out when I passed the stairs.",
		"Still awake? The incense at the altar under the stairs has gone out. I could relight it if you're busy.",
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
