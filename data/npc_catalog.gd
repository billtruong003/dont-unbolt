class_name NpcCatalog
extends RefCounted


static func get_all_npcs() -> Array[NpcProfile]:
	var res: Array[NpcProfile] = []

	var n1 := NpcProfile.new()
	n1.npc_id = &"di_nam"
	n1.display_name = "Dì Năm"
	n1.cam_channel = 4
	n1.model_path = "res://assets/models_v4/npcs_rigged/NPC_01_DiNam_Rigged.glb"
	n1.dialogue_variants = PackedStringArray([
		"Chú bảo vệ ơi, gió lùa tắt mất bát nhang ông Địa dưới cầu thang rồi, mở chốt cho dì xin hộp quẹt châm lại đi chú...",
		"Con ơi dì Năm phòng 102 dưới trệt nè... Nãy dì đi ngang thấy miếu thờ tối thui hết khói hương rồi, cho dì mượn bật lửa chút nghen.",
		"Chú trực đêm còn thức hôn? Mở cửa cho dì xin ba cây nhang ra cắm lại bàn thiên dưới gầm cầu thang cho ấm chỗ...",
	])
	n1.dialogue = n1.dialogue_variants[0]
	n1.real_evidence_text = "CH-4: Bát hương đang tối/tắt, không có ai ở miếu; CH-2 thấy bóng lưng Dì Năm."
	n1.fake_evidence_text = "CH-4: Nhang vẫn đang cháy sáng rực!"
	n1.doppelganger_text = "CH-4: Thấy chính Dì Năm thứ hai vẫn đang đứng khấn ở miếu!"
	n1.reward_id = &"refill_dp2"
	res.append(n1)

	var n2 := NpcProfile.new()
	n2.npc_id = &"hoang_gymer"
	n2.display_name = "Hoàng Gymer"
	n2.cam_channel = 3
	n2.model_path = "res://assets/models_v4/npcs_rigged/NPC_02_HoangGymer_Rigged.glb"
	n2.dialogue_variants = PackedStringArray([
		"Anh trai ơi! Nãy em tập khuya làm rớt bình shaker xanh ngoài sân phơi đồ, mở chốt cho em mượn chùm chìa khóa phụ lấy lại với!",
		"Anh bảo vệ ơi mở giúp em một tí! Bình nước tập gym xanh của em lăn ngay dưới chân giàn phơi đồ tầng 3 kìa!",
		"Ông anh còn thức không? Cho em mượn cây móc lấy lại cái bình shaker xanh rớt bên khu phơi đồ chút xíu!",
	])
	n2.dialogue = n2.dialogue_variants[0]
	n2.real_evidence_text = "CH-3: Bình shaker xanh nằm rõ dưới sàn cạnh giàn phơi; CH-2 có bóng lưng."
	n2.fake_evidence_text = "CH-3: Sàn sân phơi trống trơn, không có bình shaker nào!"
	n2.doppelganger_text = "CH-3: Có quái vật bám trên trần sân phơi!"
	n2.reward_id = &"refill_dp1"
	res.append(n2)

	var n3 := NpcProfile.new()
	n3.npc_id = &"chi_lan"
	n3.display_name = "Chị Lan"
	n3.cam_channel = 3
	n3.model_path = "res://assets/models_v4/npcs_rigged/NPC_03_ChiLan_Rigged.glb"
	n3.dialogue_variants = PackedStringArray([
		"Chú ơi, bóng đèn khu phơi đồ tầng chị tự dưng chớp nháy xẹt điện ghê quá, mở cửa cho chị xin cái bóng dự phòng đi...",
		"Em ơi mở cửa giúp chị Lan phòng 404 với... Đèn ngoài hành lang phơi đồ chập mạch nháy loạn xạ nãy giờ sợ muốn xỉu...",
		"Có ai trong phòng trực không?! Đèn trên sân phơi đồ chớp tắt tối thui rồi chú ơi, mở chốt cho chị báo chút việc!",
	])
	n3.dialogue = n3.dialogue_variants[0]
	n3.real_evidence_text = "CH-3: Đèn sân phơi đang chớp tắt liên tục thật; CH-2 có bóng lưng áo đỏ."
	n3.fake_evidence_text = "CH-3: Đèn sân phơi vẫn sáng trưng êm ru không hề chớp!"
	n3.doppelganger_text = "CH-3: Quái vật Crawler đang bám ngược trên trần nhà!"
	n3.reward_id = &"calm_complain"
	res.append(n3)

	var n4 := NpcProfile.new()
	n4.npc_id = &"anh_hau"
	n4.display_name = "Anh Hậu Shipper"
	n4.cam_channel = 1
	n4.model_path = "res://assets/models_v4/npcs_rigged/NPC_04_AnhHauShipper_Rigged.glb"
	n4.dialogue_variants = PackedStringArray([
		"Anh trai mở chốt cho em giao hộp cơm tấm sườn bì chả lên lầu 3 với, chiếc Dream em mới dựng sát cổng nhà xe nè!",
		"Anh bảo vệ ơi! Đơn cháo đêm khách phòng 204 đặt, xe máy với thùng hàng trắng em để ngay dưới đèn cổng CH-1 đó!",
		"Mở cửa cho thằng Hậu giao lẹ đơn đồ ăn khuya anh ruột ơi, xe Dream còn dựng ngay cổng rào sắt nè!",
	])
	n4.dialogue = n4.dialogue_variants[0]
	n4.real_evidence_text = "CH-1: Xe Dream dựng ở cổng có hộp đồ ăn trắng trên yên."
	n4.fake_evidence_text = "CH-1: Cổng sắt nhà xe trống không, không có chiếc xe máy nào!"
	n4.doppelganger_text = "CH-1: Có bóng đen đứng sừng sững sát cạnh xe máy!"
	n4.reward_id = &"iced_coffee"
	res.append(n4)

	var n5 := NpcProfile.new()
	n5.npc_id = &"chu_tu"
	n5.display_name = "Chú Tư Xe Ôm"
	n5.cam_channel = 1
	n5.model_path = "res://assets/models_v4/npcs_rigged/NPC_05_ChuTuXeOm_Rigged.glb"
	n5.dialogue_variants = PackedStringArray([
		"Chú em bảo vệ ơi, chú Tư chạy cuốc xe ôm cuối mới dựng chiếc Dream ngoài cổng nhà xe, mở chốt cho chú gửi bình ắc-quy vô sạc nhờ chút!",
		"Mở giùm chú Tư cái chốt cửa sắt chú em ơi, mưa ướt lạnh quá, xe Dream chú đậu sát rào cổng CH-1 rồi đó!",
		"Cậu bảo vệ còn thức không? Chú Tư đầu hẻm mới đậu xe ngoài cổng nè, cho chú xin ly nước ấm với!",
	])
	n5.dialogue = n5.dialogue_variants[0]
	n5.real_evidence_text = "CH-1: Chiếc xe Dream của Chú Tư đang đậu ngay cổng sắt."
	n5.fake_evidence_text = "CH-1: Ngoài cổng sắt trống trơn không thấy xe Dream của Chú Tư!"
	n5.doppelganger_text = "CH-1: Có bóng đen dị thường đứng cạnh xe ngoài cổng!"
	n5.reward_id = &"ginger_tea_dp1"
	res.append(n5)

	var n6 := NpcProfile.new()
	n6.npc_id = &"em_minh"
	n6.display_name = "Em Minh Sinh Viên"
	n6.cam_channel = 3
	n6.model_path = "res://assets/models_v4/npcs_rigged/NPC_06_EmMinhSinhVien_Rigged.glb"
	n6.dialogue_variants = PackedStringArray([
		"Anh bảo vệ ơi, em Minh sinh viên thuê phòng 308 nè! Chiều em để quên bình nước xanh ngay chỗ giàn phơi đồ, mở cho em xin chìa khóa sân phơi với ạ!",
		"Anh ơi làm ơn mở chốt giùm em chút, ôn thi khuya khát nước quá mà bình nước em bỏ quên dưới sàn khu phơi đồ CH-3 mất rồi!",
		"Chú bảo vệ ơi, cho con mượn chìa khóa lên sân phơi lấy đồ với cái bình nước để dưới chân giàn phơi hồi tối ạ!",
	])
	n6.dialogue = n6.dialogue_variants[0]
	n6.real_evidence_text = "CH-3: Có bình nước nằm dưới sàn cạnh giàn phơi đồ, trần nhà bình thường."
	n6.fake_evidence_text = "CH-3: Sàn sân phơi sạch trơn không hề có bình nước nào!"
	n6.doppelganger_text = "CH-3: Thấy quái vật bám ngược trên trần sân phơi!"
	n6.reward_id = &"thermos_topup"
	res.append(n6)

	var n7 := NpcProfile.new()
	n7.npc_id = &"sv_bach_khoa"
	n7.display_name = "Nam SV Bách Khoa"
	n7.cam_channel = 4
	n7.model_path = "res://assets/models_v4/npcs_rigged/NPC_07_SinhVienBachKhoa_Rigged.glb"
	n7.dialogue_variants = PackedStringArray([
		"Anh bảo vệ ơi, em Nam học Bách Khoa lầu 2 mới đi làm đồ án về, đi ngang gầm cầu thang thấy bát nhang miếu thờ tắt lạnh rồi nên xuống báo anh!",
		"Anh trai ơi mở chốt cho em mượn cây tua-vít chút! Tiện em thấy bàn thờ chỗ cầu thang CH-4 tắt hết lửa nhang rồi kìa!",
		"Anh trực ca đêm ơi, ngoài hốc miếu thờ cầu thang gió thổi tắt sạch nhang đèn rồi, mở cửa em phụ thắp lại cho đỡ rợn!",
	])
	n7.dialogue = n7.dialogue_variants[0]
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
		r.text = d[1]
		out.append(r)
	return out


static func get_sleeper_rule() -> NightRule:
	var r := NightRule.new()
	r.rule_id = &"RULE_SLEEPER_CURSE"
	r.text = "Nó đã lẻn vào lúc mày ngủ. Kẻ gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ."
	r.is_sleeper_curse = true
	return r
