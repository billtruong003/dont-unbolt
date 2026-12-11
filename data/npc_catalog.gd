class_name NpcCatalog
extends RefCounted

const CCTV_CLEAR: Array[StringName] = [&"CCTV_1_CLEAR", &"CCTV_2_CLEAR", &"CCTV_3_CLEAR", &"CCTV_4_CLEAR"]
const CCTV_ODD: Array[StringName] = [&"CCTV_1_ODD", &"CCTV_2_ODD", &"CCTV_3_ODD", &"CCTV_4_ODD"]


static func get_cctv_clue(channel: int, case_data: Dictionary) -> StringName:
	var profile := case_data.get("npc") as NpcProfile
	if profile == null or (channel != 2 and channel != profile.cam_channel):
		return &""
	var has_mismatch: bool = not bool(case_data.get("is_real", false))
	var clues: Array[StringName] = CCTV_ODD if has_mismatch else CCTV_CLEAR
	return clues[clampi(channel, 1, 4) - 1]


static func get_all_npcs() -> Array[NpcProfile]:
	var res: Array[NpcProfile] = []

	var n1 := NpcProfile.new()
	n1.npc_id = &"di_nam"
	n1.display_name = "Dì Năm"
	n1.display_name_en = "Auntie Nam (Rm 102)"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb"
	n1.dialogue_variants = PackedStringArray([
		"Chú bảo vệ ơi, gió lùa tắt mất bát nhang ông Địa dưới cầu thang rồi, mở chốt cho dì xin hộp quẹt châm lại đi chú...",
		"Con ơi dì Năm phòng 102 dưới trệt nè... Nãy dì đi ngang thấy miếu thờ tối thui hết khói hương rồi, cho dì mượn bật lửa chút nghen.",
		"Chú trực đêm còn thức hôn? Mở cửa cho dì xin ba cây nhang ra cắm lại bàn thiên dưới gầm cầu thang cho ấm chỗ...",
	])
	n1.dialogue = n1.dialogue_variants[0]
	n1.dialogue_variants_en = PackedStringArray([
		"Guard son, cold wind blew out the Earth God incense under the stairs... Unbolt the door and lend Auntie a lighter to relight it...",
		"Son, it's Auntie Nam from 102... The stairwell shrine went pitch dark with zero smoke, let me borrow matches for a moment.",
		"Still awake on night watch? Open up so Auntie can light three fresh incense sticks over the old stairwell slab...",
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
		"Anh trai ơi! Nãy em tập khuya làm rớt bình shaker xanh ngoài sân phơi đồ, mở chốt cho em mượn chùm chìa khóa phụ lấy lại với!",
		"Anh bảo vệ ơi mở giúp em một tí! Bình nước tập gym xanh của em lăn ngay dưới chân giàn phơi đồ tầng 3 kìa!",
		"Ông anh còn thức không? Cho em mượn cây móc lấy lại cái bình shaker xanh rớt bên khu phơi đồ chút xíu!",
	])
	n2.dialogue = n2.dialogue_variants[0]
	n2.dialogue_variants_en = PackedStringArray([
		"Bro! Dropped my neon shaker bottle out on the laundry deck after a late workout—unbolt the door and lend me the spare key!",
		"Hey guard bro, help me out! My blue gym bottle rolled right under the 3rd-floor drying rack!",
		"Still up man? Let me grab the hook pole to fish my shaker bottle off the laundry balcony real quick!",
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
		"Chú ơi, bóng đèn khu phơi đồ tầng chị tự dưng chớp nháy xẹt điện ghê quá, mở cửa cho chị xin cái bóng dự phòng đi...",
		"Em ơi mở cửa giúp chị Lan phòng 404 với... Đèn ngoài hành lang phơi đồ chập mạch nháy loạn xạ nãy giờ sợ muốn xỉu...",
		"Có ai trong phòng trực không?! Đèn trên sân phơi đồ chớp tắt tối thui rồi chú ơi, mở chốt cho chị báo chút việc!",
	])
	n3.dialogue = n3.dialogue_variants[0]
	n3.dialogue_variants_en = PackedStringArray([
		"Guard! The tube light on our laundry deck started arcing and flickering wildly—please open up and spare a replacement bulb...",
		"Please open the door, it's Lan from 404... The laundry corridor light has been shorting out nonstop, I'm terrified...",
		"Anyone in the booth?! The 3rd-floor laundry light keeps strobing in the dark—let me report this quick!",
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
		"Anh trai mở chốt cho em giao hộp cơm tấm sườn bì chả lên lầu 3 với, chiếc Dream em mới dựng sát cổng nhà xe nè!",
		"Anh bảo vệ ơi! Đơn cháo đêm khách phòng 204 đặt, xe máy với thùng hàng trắng em để ngay dưới đèn cổng CH-1 đó!",
		"Mở cửa cho thằng Hậu giao lẹ đơn đồ ăn khuya anh ruột ơi, xe Dream còn dựng ngay cổng rào sắt nè!",
	])
	n4.dialogue = n4.dialogue_variants[0]
	n4.dialogue_variants_en = PackedStringArray([
		"Big bro, buzz me in to run a broken-rice box up to the 3rd floor—parked my Dream motorbike right under the CH-1 gate lamp!",
		"Night guard! Late porridge order for Room 204—my bike and white delivery box are sitting right outside the iron gate on CH-1!",
		"Unbolt the latch for Hau real quick bro, hot supper delivery—my Dream bike's idling right at the front gate!",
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
		"Chú em bảo vệ ơi, chú Tư chạy cuốc xe ôm cuối mới dựng chiếc Dream ngoài cổng nhà xe, mở chốt cho chú gửi bình ắc-quy vô sạc nhờ chút!",
		"Mở giùm chú Tư cái chốt cửa sắt chú em ơi, mưa ướt lạnh quá, xe Dream chú đậu sát rào cổng CH-1 rồi đó!",
		"Cậu bảo vệ còn thức không? Chú Tư đầu hẻm mới đậu xe ngoài cổng nè, cho chú xin ly nước ấm với!",
	])
	n5.dialogue = n5.dialogue_variants[0]
	n5.dialogue_variants_en = PackedStringArray([
		"Kid, it's Uncle Tu after my last fare—parked my Dream bike at the garage gate, let me plug my battery in to charge a bit!",
		"Open the latch for Uncle Tu, freezing rain tonight—my motorbike is parked right beside the CH-1 gate bars!",
		"Still awake in there kid? Uncle Tu from the alley corner just pulled up outside the gate—spare a cup of hot tea!",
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
		"Anh bảo vệ ơi, em Minh sinh viên thuê phòng 308 nè! Chiều em để quên bình nước xanh ngay chỗ giàn phơi đồ, mở cho em xin chìa khóa sân phơi với ạ!",
		"Anh ơi làm ơn mở chốt giùm em chút, ôn thi khuya khát nước quá mà bình nước em bỏ quên dưới sàn khu phơi đồ CH-3 mất rồi!",
		"Chú bảo vệ ơi, cho con mượn chìa khóa lên sân phơi lấy đồ với cái bình nước để dưới chân giàn phơi hồi tối ạ!",
	])
	n6.dialogue = n6.dialogue_variants[0]
	n6.dialogue_variants_en = PackedStringArray([
		"Excuse me sir, it's Minh from Room 308! Left my blue water bottle by the laundry rack—could I borrow the deck key please?",
		"Please open up for a second, cramming for exams and left my bottle down on the CH-3 laundry floor!",
		"Sir, could I borrow the key to grab my laundry and the water bottle sitting under the drying rack?",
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
		"Anh bảo vệ ơi, em Nam học Bách Khoa lầu 2 mới đi làm đồ án về, đi ngang gầm cầu thang thấy bát nhang miếu thờ tắt lạnh rồi nên xuống báo anh!",
		"Anh trai ơi mở chốt cho em mượn cây tua-vít chút! Tiện em thấy bàn thờ chỗ cầu thang CH-4 tắt hết lửa nhang rồi kìa!",
		"Anh trực ca đêm ơi, ngoài hốc miếu thờ cầu thang gió thổi tắt sạch nhang đèn rồi, mở cửa em phụ thắp lại cho đỡ rợn!",
	])
	n7.dialogue = n7.dialogue_variants[0]
	n7.dialogue_variants_en = PackedStringArray([
		"Hey guard bro, Nam from 2nd floor getting back from lab—noticed the stairwell shrine incense on CH-4 went stone cold!",
		"Bro open up so I can borrow a screwdriver! Also heads-up: the stairwell altar incense on CH-4 completely burned out!",
		"Night watch! Drafts snuffed out every stick of incense at the stairwell shrine—let me help relight it before things get weird!",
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
