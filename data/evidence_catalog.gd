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
		"title_vi": "Vòng cẩm thạch nứt",
		"title_en": "Cracked jade bangle",
		"description_vi": "Vòng xanh ngả đục, nứt rời ở hai đầu.",
		"description_en": "A cloudy green bangle with two broken ends.",
		"inscription_vi": "Không thấy chữ đọc được.",
		"inscription_en": "No legible lettering.",
		"thought_vi": "Chị Lan có nhắc tới Thủy. Không biết chị có nhận ra chiếc vòng này không.",
		"thought_en": "Lan mentioned Thuy. I wonder if she'd recognize this.",
		"hint_vi": "Gợi ý: Tìm quanh khu Cầu Thang hoặc Hành Lang.",
		"hint_en": "Hint: Search near the Stairwell or Hallway.",
	},
	{
		"id": &"EV_02", "group": &"victims", "color": Color(0.76, 0.62, 0.34),
		"model_path": "res://assets/models_v4/props/evidence/EV_02_DreamKeyring.glb",
		"title_vi": "Chùm chìa khóa Honda Dream",
		"title_en": "Honda Dream keyring",
		"description_vi": "Chìa khóa gỉ bám vào thẻ nhựa xanh.",
		"description_en": "A rusted key hangs from a blue plastic tag.",
		"inscription_vi": "BK 96 · HONDA DREAM",
		"inscription_en": "BK 96 · HONDA DREAM",
		"thought_vi": "BK 96… Có thể là khóa xe của một người học Bách Khoa. Nó nằm đây từ khi nào?",
		"thought_en": "BK 96… Could be a student's keys. How long have they been here?",
		"hint_vi": "Gợi ý: Có thể rơi ở khu Nhà Xe hoặc Sảnh Chờ.",
		"hint_en": "Hint: May have dropped in the Garage or Lobby.",
	},
	{
		"id": &"EV_03", "group": &"victims", "color": Color(0.86, 0.80, 0.62),
		"model_path": "res://assets/models_v4/props/evidence/EV_03_ChildSandal.glb",
		"title_vi": "Chiếc dép tổ ong nhỏ",
		"title_en": "Child's rubber sandal",
		"description_vi": "Một chiếc dép nhựa cỡ nhỏ, quai sờn và đế bám cặn.",
		"description_en": "One small rubber sandal, worn at the strap, with grit on the sole.",
		"inscription_vi": "Không thấy chữ đọc được.",
		"inscription_en": "No legible lettering.",
		"thought_vi": "Một chiếc thôi. Không biết chiếc kia có còn ở trong hầm.",
		"thought_en": "Just the one. I wonder if the other is still downstairs.",
		"hint_vi": "Gợi ý: Soi kỹ các góc tối ở Cầu Thang & Ngã Ba.",
		"hint_en": "Hint: Check dark corners near Stairs & T-Junction.",
	},
	{
		"id": &"EV_04", "group": &"victims", "color": Color(0.32, 0.36, 0.42),
		"model_path": "res://assets/models_v4/props/evidence/EV_04_CassetteTape.glb",
		"title_vi": "Băng cassette ướt",
		"title_en": "Waterlogged cassette tape",
		"description_vi": "Cuộn băng ướt, nhãn giấy sẫm màu ở mép.",
		"description_en": "A damp cassette with dark stains along the edges of the label.",
		"inscription_vi": "TDK D60 • MẶT A · HẦM B1 — ĐÊM 13/11/97 · (ĐỪNG NGHE MỘT MÌNH)",
		"inscription_en": "TDK D60 * SIDE A · B1 BASEMENT - NOV 13 · (DO NOT LISTEN ALONE)",
		"thought_vi": "Người ghi băng nghe được gì dưới đó? Mình chỉ có cái nhãn.",
		"thought_en": "What did they hear down there? All I've got is the label.",
		"hint_vi": "Gợi ý: Tìm quanh Sảnh Chờ hoặc Phòng Trực.",
		"hint_en": "Hint: Search around the West Lobby or SafeRoom.",
	},
	{
		"id": &"EV_05", "group": &"coverup", "color": Color(0.84, 0.78, 0.66),
		"model_path": "res://assets/models_v4/props/evidence/EV_05_CementInvoice.glb",
		"title_vi": "Hóa đơn 40 bao xi măng",
		"title_en": "Invoice for 40 bags of cement",
		"description_vi": "Tờ hóa đơn nhăn, có dòng số lượng in đỏ và dấu đã trả tiền.",
		"description_en": "A creased invoice with the quantity picked out in red and a paid stamp.",
		"inscription_vi": "HÓA ĐƠN BÁN LẺ · VLXD HÙNG PHÁT — Q.5 · 11/11/1997 · 40 BAO XI MĂNG · Nơi giao: HẦM B1 CHUNG CƯ · ĐÃ THANH TOÁN",
		"inscription_en": "RETAIL INVOICE · HUNG PHAT SUPPLY - D5 · 40 BAGS OF CEMENT · Drop: B1 BASEMENT · PAID IN FULL",
		"thought_vi": "Từng đó xi măng chở xuống B1. Dì Năm nói họ xây kín lối cũ. Có khi đây là hóa đơn đợt đó.",
		"thought_en": "All that cement delivered to B1. Auntie Nam said they sealed the old stairs. Could this be from that job?",
		"hint_vi": "Gợi ý: Kiểm tra khu Hòm Thư, Sảnh hoặc Cầu Thang.",
		"hint_en": "Hint: Check Mailboxes, Lobby, or Stairwell.",
	},
	{
		"id": &"EV_06", "group": &"coverup", "color": Color(0.88, 0.82, 0.72),
		"model_path": "res://assets/models_v4/props/evidence/EV_06_TempContract.glb",
		"title_vi": "Hợp đồng bảo vệ thời vụ",
		"title_en": "Temporary guard contract",
		"description_vi": "Tờ hợp đồng ố ở góc dưới, chỗ đóng dấu còn trống.",
		"description_en": "A contract stained at the bottom, with an empty space for the stamp.",
		"inscription_vi": "HỢP ĐỒNG LAO ĐỘNG (TẠM THỜI) · Bên B: Nguyễn Minh Tuấn · Bảo vệ ca đêm B1 · 03 tháng (1997)",
		"inscription_en": "TEMP CONTRACT · Party B: N. M. Tuan · Post: B1 Night Guard · Term: 3 Months (1997)",
		"thought_vi": "Anh Tuấn đã trực ở B1 từ năm ngoái. Anh biết lúc đó đã xảy ra chuyện gì?",
		"thought_en": "Tuan was already on the B1 night shift last year. What did he see?",
		"hint_vi": "Gợi ý: Rọi đèn pin quanh Phòng Trực & Sảnh Chờ.",
		"hint_en": "Hint: Sweep Flashlight around SafeRoom & Lobby.",
	},
	{
		"id": &"EV_07", "group": &"coverup", "color": Color(0.68, 0.24, 0.20),
		"model_path": "res://assets/models_v4/props/evidence/EV_07_CoaxDiagram.glb",
		"title_vi": "Sơ đồ cáp camera hầm",
		"title_en": "Basement camera wiring diagram",
		"description_vi": "Sơ đồ có bốn đường mực đen và một nhánh đỏ tách riêng.",
		"description_en": "A wiring sketch with four black lines and a separate red branch.",
		"inscription_vi": "SƠ ĐỒ CÁP ĐỒNG TRỤC CCTV — TẦNG HẦM · CH-0 (HẦM B1 - CẤM)",
		"inscription_en": "BASEMENT CCTV COAXIAL DIAGRAM · CH-0",
		"thought_vi": "Nhánh đỏ có phải sợi dư Nam thấy không? Sơ đồ chẳng cho biết đầu bên kia còn nối hay đã đứt.",
		"thought_en": "Is that red line the extra cable Nam found? This doesn't show whether it's still connected.",
		"hint_vi": "Gợi ý: Tìm quanh Nhà Xe và Tủ Điện.",
		"hint_en": "Hint: Search near the Garage and Electrical Cabinet.",
	},
	{
		"id": &"EV_08", "group": &"coverup", "color": Color(0.86, 0.70, 0.42),
		"model_path": "res://assets/models_v4/props/evidence/EV_08_HushEnvelope.glb",
		"title_vi": "Phong bì tiền ca đêm",
		"title_en": "Night-shift pay envelope",
		"description_vi": "Phong bì nâu kẹp mấy tờ tiền gấp.",
		"description_en": "A brown envelope with folded banknotes tucked inside.",
		"inscription_vi": "BỒI DƯỠNG CA ĐÊM · (GIỮ KÍN)",
		"inscription_en": "NIGHT ALLOWANCE · (CONFIDENTIAL)",
		"thought_vi": "Tiền trực thôi mà cũng dặn giữ kín. Mình muốn biết họ sợ ai thấy khoản này.",
		"thought_en": "Why would they want a shift payment kept quiet? Who were they afraid would see it?",
		"hint_vi": "Gợi ý: Có thể giấu quanh Sảnh Chờ hoặc Phòng Trực.",
		"hint_en": "Hint: Likely stashed in the Lobby or SafeRoom.",
	},
	{
		"id": &"EV_09", "group": &"guards", "color": Color(0.26, 0.44, 0.68),
		"model_path": "res://assets/models_v4/props/evidence/EV_09_TuanBadge.glb",
		"title_vi": "Thẻ bảo vệ của anh Tuấn",
		"title_en": "Tuan's guard badge",
		"description_vi": "Thẻ có ảnh, mép nhựa bám bùn đen.",
		"description_en": "A photo badge with black mud along the plastic edge.",
		"inscription_vi": "THẺ BẢO VỆ · N.M. TUẤN · MÃ NV: BV-04",
		"inscription_en": "SECURITY BADGE · N.M. TUAN · ID: BV-04",
		"thought_vi": "Anh Tuấn để rơi thẻ lúc chạy sao? Cái thẻ nằm đây đâu nói được ai đang gọi mình.",
		"thought_en": "Did Tuan drop this when he ran? The badge can't tell me who's calling.",
		"hint_vi": "Gợi ý: Tìm gần Tủ Điện Nhà Xe hoặc Hành Lang.",
		"hint_en": "Hint: Search near the Garage Breaker or Hallway.",
	},
	{
		"id": &"EV_10", "group": &"guards", "color": Color(0.92, 0.76, 0.24),
		"model_path": "res://assets/models_v4/props/evidence/EV_10_YellowTalisman.glb",
		"title_vi": "Lá bùa vàng",
		"title_en": "Yellow talisman",
		"description_vi": "Giấy vàng sém cạnh, nét son đỏ chạy dọc mặt giấy.",
		"description_en": "A yellow slip with a singed edge and a red sign down the center.",
		"inscription_vi": "Nét son đỏ, dưới cùng chỉ còn đọc được “TRẤ…”.",
		"inscription_en": "A red sign above a fragment of the word for a ward.",
		"thought_vi": "Ai buộc cái này gần miếu? Chắc người đó cũng sợ nhang tắt.",
		"thought_en": "Who tied this up near the shrine? Maybe they were afraid of the incense going out, too.",
		"hint_vi": "Gợi ý: Rọi kỹ khu vực Miếu Cầu Thang DP2.",
		"hint_en": "Hint: Check closely around Stairwell Shrine DP2.",
	},
	{
		"id": &"EV_11", "group": &"guards", "color": Color(0.76, 0.82, 0.86),
		"model_path": "res://assets/models_v4/props/evidence/EV_11_PillTin.glb",
		"title_vi": "Hộp thuốc chống ngủ gục",
		"title_en": "Stay-awake pill tin",
		"description_vi": "Hộp thiếc rỗng. Nắp tròn có viền đỏ.",
		"description_en": "An empty tin with a red ring around the lid.",
		"inscription_vi": "CHỐNG NGỦ GỤC · CA ĐÊM • 1997",
		"inscription_en": "STAY AWAKE · NIGHT * 1997",
		"thought_vi": "Ca đêm năm ngoái cũng có người cố thức tới sáng như mình.",
		"thought_en": "Somebody on last year's night shift was trying just as hard to stay awake.",
		"hint_vi": "Gợi ý: Kiểm tra Sảnh Chờ hoặc góc Phòng Trực.",
		"hint_en": "Hint: Check the West Lobby or SafeRoom corners.",
	},
	{
		"id": &"EV_12", "group": &"guards", "color": Color(0.74, 0.14, 0.12),
		"model_path": "res://assets/models_v4/props/evidence/EV_12_SignedFloodOrder.glb",
		"title_vi": "Biên bản gốc dính bùn",
		"title_en": "Original flood order",
		"description_vi": "Tờ giấy nhàu có bùn khô, dấu đỏ và nét ký đè lên nhau.",
		"description_en": "A crumpled sheet with dry mud and a signature across the red stamp.",
		"inscription_vi": "LỆNH XẢ NGẬP · BIÊN BẢN KHẨN — HẦM B1. Phần còn đọc được ghi lệnh khóa chặt cửa thoát hiểm cho đến sáng.",
		"inscription_en": "FLOOD ORDER · EMERGENCY LOG. The legible entry orders the B1 fire exit bolted until morning.",
		"thought_vi": "Có chữ ký, có lệnh khóa. Vậy chốt cửa không tự kẹt như người ta vẫn nói.",
		"thought_en": "A signature and an actual order to bolt the door. That bolt didn't just jam on its own.",
		"hint_vi": "Gợi ý: Có thể xuất hiện ngẫu nhiên ở các điểm tối ngoài hành lang.",
		"hint_en": "Hint: Spawns randomly in dark spots along the corridor.",
	},
]


static func get_item(ev_id: StringName) -> Dictionary:
	for it in ITEMS:
		if it["id"] == ev_id:
			var item := it.duplicate()
			# Pickup still uses a single body until the logbook writing pass.
			item["story_vi"] = format_layers(it, false)
			item["story_en"] = format_layers(it, true)
			return item
	return {}


static func format_layers(item: Dictionary, is_en: bool) -> String:
	var suffix: String = "_en" if is_en else "_vi"
	var headings: PackedStringArray = (["Description", "Inscription", "My notes"]
		if is_en else ["Mô tả", "Chữ trên vật", "Mình nghĩ"])
	return "%s · %s\n\n%s · %s\n\n%s · %s" % [
		headings[0], item.get("description" + suffix, ""),
		headings[1], item.get("inscription" + suffix, ""),
		headings[2], item.get("thought" + suffix, ""),
	]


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
