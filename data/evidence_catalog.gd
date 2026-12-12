class_name EvidenceCatalog
extends RefCounted

const TOTAL_COUNT: int = 12

const SPAWN_SPOTS: Array[Dictionary] = [
	{"id": &"lobby_mailboxes", "pos": Vector3(-3.12, 0.88, -6.28), "zone_vi": "Sảnh Chờ (gần Hòm Thư)", "zone_en": "West Lobby (by Mailboxes)"},
	{"id": &"lobby_couch", "pos": Vector3(-4.95, 0.44, -6.58), "zone_vi": "Sảnh Chờ (góc Ghế Sofa cũ)", "zone_en": "West Lobby (old Couch)"},
	{"id": &"lobby_cooler", "pos": Vector3(-2.38, 0.04, -9.45), "zone_vi": "Sảnh Chờ (cạnh Bình Nước)", "zone_en": "West Lobby (by Water Cooler)"},
	{"id": &"garage_cabinet", "pos": Vector3(-5.05, 0.04, -13.15), "zone_vi": "Nhà Xe (gần Tủ Điện)", "zone_en": "Garage (by Elec Cabinet)"},
	{"id": &"garage_dp1", "pos": Vector3(-3.18, 0.04, -13.42), "zone_vi": "Nhà Xe (cạnh Cầu Dao DP1)", "zone_en": "Garage (by Breaker DP1)"},
	{"id": &"stair_dp2", "pos": Vector3(5.05, 0.04, -7.25), "zone_vi": "Cầu Thang (bậc Miếu Thờ DP2)", "zone_en": "Stairwell (Shrine DP2 steps)"},
	{"id": &"stair_grille", "pos": Vector3(3.12, 0.04, -9.52), "zone_vi": "Cầu Thang (cạnh Lưới Sắt khóa)", "zone_en": "Stairwell (by Locked Grille)"},
	{"id": &"tjunction", "pos": Vector3(0.88, 0.04, -8.52), "zone_vi": "Ngã Ba Hành Lang (góc tường)", "zone_en": "Hallway T-Junction corner"},
	{"id": &"hall_mid", "pos": Vector3(-0.78, 0.04, -5.20), "zone_vi": "Hành Lang Giữa (sát chân tường)", "zone_en": "Mid-Hallway baseboard"},
	{"id": &"saferoom_corner", "pos": Vector3(0.88, 0.04, -1.48), "zone_vi": "Phòng Trực (góc cửa sắt)", "zone_en": "SafeRoom (iron door corner)"},
]

const ITEMS: Array[Dictionary] = [
	{
		"id": &"EV_01", "group": &"victims", "color": Color(0.24, 0.72, 0.56),
		"model_path": "res://assets/models_v4/props/evidence/EV_01_JadeBangle.glb",
		"title_vi": "Vòng Ngọc Bích Nứt Đôi Của Cô Thủy",
		"title_en": "Thuy's Cracked Jade Bangle",
		"story_vi": "Nửa chiếc vòng cẩm thạch dính đầy bùn đen và vết cào móng tay. Mặt trong khắc tên 'Thủy - P.204'. Cô ấy đã cố cào bật nắp sắt tầng hầm B1 khi nước lũ dâng tới cổ đêm 13/11/1997.",
		"story_en": "Half a jade bangle caked in black silt with bloody fingernail scratches. Engraved inside: 'Thuy - Rm 204'. She clawed at the sealed Basement B1 hatch as floodwater rose on Nov 13, 1997.",
		"hint_vi": "Gợi ý: Tìm quanh khu Cầu Thang hoặc Hành Lang.",
		"hint_en": "Hint: Search near the Stairwell or Hallway.",
	},
	{
		"id": &"EV_02", "group": &"victims", "color": Color(0.76, 0.62, 0.34),
		"model_path": "res://assets/models_v4/props/evidence/EV_02_DreamKeyring.glb",
		"title_vi": "Chùm Chìa Khóa Honda Dream Gỉ Bùn",
		"title_en": "Silt-Rusted Honda Dream Keyring",
		"story_vi": "Móc khóa nhựa in chữ 'ĐH Bách Khoa 96'. Cậu sinh viên xuống hầm dắt xe lúc 23:40 đêm bão 13/11 rồi cánh cửa sắt hầm bị ai đó chốt ngoài lúc 23:45.",
		"story_en": "Plastic tag reading 'Polytechnic Univ. 96'. A student went down to move his bike at 23:40 during the Nov 13 storm—five minutes before someone bolted the basement gate from outside.",
		"hint_vi": "Gợi ý: Có thể rơi ở khu Nhà Xe hoặc Sảnh Chờ.",
		"hint_en": "Hint: May have dropped in the Garage or Lobby.",
	},
	{
		"id": &"EV_03", "group": &"victims", "color": Color(0.86, 0.80, 0.62),
		"model_path": "res://assets/models_v4/props/evidence/EV_03_ChildSandal.glb",
		"title_vi": "Chiếc Dép Tổ Ong Nhỏ Kẹt Khe Sắt",
		"title_en": "Child's Rubber Sandal Stuck in Gate",
		"story_vi": "Chiếc dép nhựa trẻ con bị kẹp chặt giữa khe cửa thoát hiểm tầng hầm B1 khi thợ hàn xì bịt kín đường lên. Trên quai dép vẫn còn mùi rêu nước cống nồng nặc.",
		"story_en": "A child's sandal wedged inside the Basement B1 fire-exit seam when welders sealed it shut. The strap still reeks of stagnant storm-drain moss.",
		"hint_vi": "Gợi ý: Soi kỹ các góc tối ở Cầu Thang & Ngã Ba.",
		"hint_en": "Hint: Check dark corners near Stairs & T-Junction.",
	},
	{
		"id": &"EV_04", "group": &"victims", "color": Color(0.32, 0.36, 0.42),
		"model_path": "res://assets/models_v4/props/evidence/EV_04_CassetteTape.glb",
		"title_vi": "Cuộn Băng Cassette Nhão Nước (3:33 AM)",
		"title_en": "Waterlogged Cassette Tape (3:33 AM)",
		"story_vi": "Nhãn giấy viết nguệch ngoạc: 'Ghi âm tiếng đập ống nước dưới nền trệt'. Từ 01:00 đến 03:33 sáng, tiếng gõ cầu cứu vang rền rồi tắt lịm đúng lúc nước tràn qua ống thông gió.",
		"story_en": "Scrawled label: 'Recording of pipe knocking beneath ground floor.' From 01:00 to 03:33 AM, frantic SOS hammering echoed through the pipes before stopping abruptly.",
		"hint_vi": "Gợi ý: Tìm quanh Sảnh Chờ hoặc Phòng Trực.",
		"hint_en": "Hint: Search around the West Lobby or SafeRoom.",
	},
	{
		"id": &"EV_05", "group": &"coverup", "color": Color(0.84, 0.78, 0.66),
		"model_path": "res://assets/models_v4/props/evidence/EV_05_CementInvoice.glb",
		"title_vi": "Hóa Đơn 40 Bao Xi Măng Khẩn (14/11/1997)",
		"title_en": "Rush Invoice: 40 Bags of Cement (Nov 14, 1997)",
		"story_vi": "Xuất lúc 04:30 sáng ngày 14/11/1997 — ghi rõ 'Trát kín bậc xuống hầm xe Lô C và dựng miếu thờ Ông Địa đè lên trên trước 6 giờ sáng, tuyệt đối giữ kín'.",
		"story_en": "Issued 04:30 AM Nov 14, 1997: 'Pour concrete over Block C Basement B1 stairs and erect a stairwell shrine on top before 6 AM. Strictly confidential.'",
		"hint_vi": "Gợi ý: Kiểm tra khu Hòm Thư, Sảnh hoặc Cầu Thang.",
		"hint_en": "Hint: Check Mailboxes, Lobby, or Stairwell.",
	},
	{
		"id": &"EV_06", "group": &"coverup", "color": Color(0.88, 0.82, 0.72),
		"model_path": "res://assets/models_v4/props/evidence/EV_06_TempContract.glb",
		"title_vi": "Hợp Đồng Bảo Vệ Thời Vụ Không Đóng Dấu",
		"title_en": "Unstamped Temp Guard Contract",
		"story_vi": "Mỗi năm sát ngày 13/11, Ban Quản Lý lại đăng tuyển gấp bảo vệ mới nhận tiền mặt 150.000đ/đêm không lưu hồ sơ nhân sự — để gánh thay ca trực đêm giỗ đầu hầm B1.",
		"story_en": "Every year right before Nov 13, Management hires a temp guard cash-in-hand (150,000 VND, zero paperwork) to take the anniversary shift nobody else will touch.",
		"hint_vi": "Gợi ý: Rọi đèn pin quanh Phòng Trực & Sảnh Chờ.",
		"hint_en": "Hint: Sweep Flashlight around SafeRoom & Lobby.",
	},
	{
		"id": &"EV_07", "group": &"coverup", "color": Color(0.68, 0.24, 0.20),
		"model_path": "res://assets/models_v4/props/evidence/EV_07_CoaxDiagram.glb",
		"title_vi": "Sơ Đồ Đấu Tắt Cáp Kênh Âm CH-0",
		"title_en": "Coaxial Cut Diagram: Negative Channel CH-0",
		"story_vi": "Sợi cáp đồng trục số 5 nối xuống camera hầm B1 đã bị chặt đứt từ năm 1997, nhưng không hiểu sao tín hiệu ở dải tần âm [-13.4 MHz] vẫn tự dội ngược lên màn CRT phòng trực.",
		"story_en": "Coax cable #5 leading to Basement B1 was severed in 1997—yet somehow a phantom video feed at [-13.4 MHz] still bleeds straight back onto the guard's CRT.",
		"hint_vi": "Gợi ý: Tìm quanh Nhà Xe và Tủ Điện.",
		"hint_en": "Hint: Search near the Garage and Electrical Cabinet.",
	},
	{
		"id": &"EV_08", "group": &"coverup", "color": Color(0.86, 0.70, 0.42),
		"model_path": "res://assets/models_v4/props/evidence/EV_08_HushEnvelope.glb",
		"title_vi": "Phong Bì 150.000đ Kèm Giấy Cam Kết Bịt Miệng",
		"title_en": "150,000 VND Hush-Money Envelope",
		"story_vi": "Bên trong kẹp sẵn tờ cam kết in sẵn dòng chữ: 'Tôi xác nhận không nghe thấy tiếng gõ dưới nền gạch tầng trệt trong ca trực đêm 13/11.'",
		"story_en": "Contains a printed pledge to keep quiet: 'I hereby affirm I heard no knocking beneath the ground-floor tiles during the Nov 13 night watch.'",
		"hint_vi": "Gợi ý: Có thể giấu quanh Sảnh Chờ hoặc Phòng Trực.",
		"hint_en": "Hint: Likely stashed in the Lobby or SafeRoom.",
	},
	{
		"id": &"EV_09", "group": &"guards", "color": Color(0.26, 0.44, 0.68),
		"model_path": "res://assets/models_v4/props/evidence/EV_09_TuanBadge.glb",
		"title_vi": "Thẻ Tên Bảo Vệ Của Anh Tuấn Dính Bùn Đen",
		"title_en": "Tuan's Mud-Stained Guard Badge",
		"story_vi": "Thẻ tên 'Nguyễn Minh Tuấn — Tổ Bảo Vệ Lô C' rơi ngập trong vệt bùn đen tanh nồng. Nếu anh Tuấn thực sự đã về quê gấp trước nửa đêm... vậy ai là người vừa gọi điện cho bạn lúc 00:00?!",
		"story_en": "ID badge 'Nguyen Minh Tuan — Block C Security' soaked in foul black silt. If Tuan truly went home before midnight... then WHO called you on the desk phone at 00:00?!",
		"hint_vi": "Gợi ý: Tìm gần Tủ Điện Nhà Xe hoặc Hành Lang.",
		"hint_en": "Hint: Search near the Garage Breaker or Hallway.",
	},
	{
		"id": &"EV_10", "group": &"guards", "color": Color(0.92, 0.76, 0.24),
		"model_path": "res://assets/models_v4/props/evidence/EV_10_YellowTalisman.glb",
		"title_vi": "Lá Bùa Vàng Cháy Xém Dưới Chân Miếu",
		"title_en": "Scorched Yellow Talisman Slip",
		"story_vi": "Mặt sau viết vội bằng mực đỏ: 'Ba nén hương dưới gầm cầu thang là chốt trấn duy nhất. Hương tắt thì nước hầm trồi lên; chỉ có ánh đèn pin chiếu thẳng mới ép nó lặn xuống.'",
		"story_en": "Red ink scrawled on the back: 'The three stairwell incense sticks are the only seal. If they die, basement water rises; only a direct flashlight beam forces them back down.'",
		"hint_vi": "Gợi ý: Rọi kỹ khu vực Miếu Cầu Thang DP2.",
		"hint_en": "Hint: Check closely around Stairwell Shrine DP2.",
	},
	{
		"id": &"EV_11", "group": &"guards", "color": Color(0.76, 0.82, 0.86),
		"model_path": "res://assets/models_v4/props/evidence/EV_11_PillTin.glb",
		"title_vi": "Vỏ Hộp Thuốc Chống Ngủ Gục Rỗng Không",
		"title_en": "Empty Stay-Awake Pill Tin",
		"story_vi": "Ghi chú của bảo vệ năm ngoái: 'Đừng bao giờ gục ngủ trên bàn trực. Cứ mỗi lần tao chợp mắt, tờ giấy quy tắc lại tự rướm máu mọc thêm dòng luật chết người.'",
		"story_en": "Note from last year's guard: 'Never pass out at the desk. Every time I blacked out, blood seeped onto the rules sheet and wrote a deadly new rule.'",
		"hint_vi": "Gợi ý: Kiểm tra Sảnh Chờ hoặc góc Phòng Trực.",
		"hint_en": "Hint: Check the West Lobby or SafeRoom corners.",
	},
	{
		"id": &"EV_12", "group": &"guards", "color": Color(0.74, 0.14, 0.12),
		"model_path": "res://assets/models_v4/props/evidence/EV_12_SignedFloodOrder.glb",
		"title_vi": "Biên Bản Gốc Dính Bùn Có Chữ Ký Tổ Trưởng",
		"title_en": "Signed 1997 Flood Order (Original)",
		"story_vi": "Bằng chứng thép đóng dấu đỏ Ban Quản Lý đêm 13/11/1997: 'Lệnh khóa chốt cửa sắt hầm B1 để ngăn nước lũ tràn làm cháy máy phát điện tầng trệt.' Đủ cơ sở khởi tố hình sự ngay 06:00 sáng!",
		"story_en": "Damning stamped order from Nov 13, 1997: 'Bolt Basement B1 iron gate shut to stop floodwater from shorting the ground generator.' Ironclad proof for Ward Police at 06:00 AM!",
		"hint_vi": "Gợi ý: Có thể xuất hiện ngẫu nhiên ở các điểm tối ngoài hành lang.",
		"hint_en": "Hint: Spawns randomly in dark spots along the corridor.",
	},
]


static func get_item(ev_id: StringName) -> Dictionary:
	for it in ITEMS:
		if it["id"] == ev_id:
			return it
	return {}


static func instantiate_evidence_mesh(ev_id: StringName, target_max_dim: float = 0.22) -> Node3D:
	var it := get_item(ev_id)
	var holder := Node3D.new()
	holder.name = "Mesh_%s" % String(ev_id)
	var mpath: String = str(it.get("model_path", ""))
	if not mpath.is_empty() and ResourceLoader.exists(mpath):
		var ps := load(mpath) as PackedScene
		if ps != null:
			var inst := ps.instantiate() as Node3D
			if inst != null:
				holder.add_child(inst)
				var bounds := _compute_local_aabb(inst)
				if bounds.size.length() > 0.0005:
					var max_d := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
					var sc := clampf(target_max_dim / max_d, 0.25, 3.2)
					inst.scale = Vector3.ONE * sc
					var center := bounds.position + bounds.size * 0.5
					inst.position = Vector3(-center.x * sc, -bounds.position.y * sc, -center.z * sc)
				var psx_applier := preload("res://scripts/psx_material_applier.gd")
				psx_applier.apply_locale_textures(inst, psx_applier._get_active_lang())
				return holder
	# Fallback distinct colored 3D placeholder if GLB unavailable
	var mi := MeshInstance3D.new()
	var is_round: bool = (hash(String(ev_id)) % 2 == 0)
	if is_round:
		var sm := SphereMesh.new()
		sm.radius = target_max_dim * 0.36
		sm.height = target_max_dim * 0.72
		mi.mesh = sm
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(target_max_dim * 0.85, target_max_dim * 0.25, target_max_dim)
		mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = it.get("color", Color(0.82, 0.75, 0.62)) as Color
	mat.roughness = 0.65
	mi.material_override = mat
	mi.position = Vector3(0.0, target_max_dim * 0.25, 0.0)
	holder.add_child(mi)
	return holder


static func _compute_local_aabb(root_n: Node) -> AABB:
	var out := AABB()
	var has_any := false
	var stack: Array[Node] = [root_n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var ab := mi.mesh.get_aabb()
				if not has_any:
					out = ab
					has_any = true
				else:
					out = out.merge(ab)
		for ch in cur.get_children():
			stack.append(ch)
	return out
