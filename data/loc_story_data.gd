class_name LocStoryData
extends RefCounted

const STRINGS := {
	&"CONSEQUENCE_DP1": {&"vi": "Mình mở cửa cho kẻ giả. Nó vừa giật sập cầu dao trong ga-ra.", &"en": "I let a mimic in. It tripped the garage breaker."},
	&"CONSEQUENCE_DP2": {&"vi": "Kẻ giả lọt vào rồi. Nó thổi tắt nhang dưới chân cầu thang.", &"en": "I let a mimic in. It snuffed out the incense by the stairs."},
	&"CONSEQUENCE_TEA": {&"vi": "Kẻ giả hất đổ trà trên bàn. Phải đi hứng thêm nếu phích cạn.", &"en": "The mimic spilled my tea. If the flask runs dry, I'll have to refill it."},
	&"CONSEQUENCE_STOCK": {&"vi": "Kẻ giả lấy mất một nén nhang dự trữ trên bàn.", &"en": "The mimic stole one of my spare incense sticks."},
	&"CONSEQUENCE_MIMIC": {&"vi": "Mình vừa mở cửa cho kẻ giả.", &"en": "I just let a mimic in."},
	&"CONSEQUENCE_REJECTION": {&"vi": "Mình vừa đuổi nhầm cư dân. Họ sẽ giữ đồ tiếp tế và báo ban quản lý.", &"en": "I turned away a real resident. They'll take their supplies back and complain to management."},
	&"FEAR_CRITICAL": {&"vi": "Run quá, chẳng nhìn rõ gì nữa. Có trà hay thuốc lá thì dùng ngay.", &"en": "I'm shaking so badly I can hardly see. I need tea or a cigarette."},
	&"REPORT_DAWN": {&"vi": "Trụ đến bình minh.", &"en": "You made it to dawn."},
	&"REPORT_COMPLAINTS": {&"vi": "Khiếu nại của cư dân chạm giới hạn.", &"en": "Resident complaints reached the limit."},
	&"REPORT_FEAR": {&"vi": "Hoảng sợ chạm 100%.", &"en": "Fear reached 100%."},
	&"REPORT_CAUGHT": {&"vi": "Thực thể đột nhập vào phòng trực.", &"en": "An entity breached the booth."},
	&"REPORT_DEFENSES": {&"vi": "Cầu dao và nhang cùng tắt.", &"en": "The breaker and incense both went out."},
	&"REPORT_FLOOD": {&"vi": "Vũng nước đen tràn từ cầu thang.", &"en": "Black water breached the stairwell."},
	&"RULE_NO_DI_NAM": {
		&"vi": "Đêm nay Dì Năm (P.102) về quê giỗ con — ai xưng Dì Năm gõ cửa là GIẢ.",
		&"en": "Tonight Auntie Nam (Rm 102) left town — anyone claiming to be Auntie Nam is FAKE.",
	},
	&"RULE_NO_SHIPPER_3AM": {
		&"vi": "Sau 3:00 AM cổng ngoài khóa xích — cấm mở cho Anh Hậu Shipper hay Chú Tư Xe Ôm.",
		&"en": "After 3:00 AM the outer gate is chained — never open for Hau (Delivery) or Uncle Tu.",
	},
	&"RULE_LAUNDRY_LOCKED": {
		&"vi": "Sân phơi lầu 3 đã niêm phong từ 11h đêm — ai xin chìa khóa lấy đồ sân phơi là GIẢ.",
		&"en": "3rd-floor laundry deck was sealed at 11 PM — anyone asking for laundry keys is FAKE.",
	},
	&"RULE_NO_RED_2AM": {
		&"vi": "Sau 2:00 AM tuyệt đối không mở cửa cho phụ nữ mặc áo đỏ (Chị Lan).",
		&"en": "After 2:00 AM never open the door for a woman wearing crimson red (Ms. Lan).",
	},
	&"RULE_BREAKER_OFF_LOCK": {
		&"vi": "Khi đèn báo Tủ Điện (DP1) nháy ĐỎ, cấm mở chốt cửa cho bất kỳ ai.",
		&"en": "While Garage Breaker (DP1) warning light is RED, do not unlock the door for anyone.",
	},
	&"RULE_INCENSE_OFF_LOCK": {
		&"vi": "Khi đèn báo Bát Hương (DP2) nháy ĐỎ, phong ấn hầm vỡ — cấm mở cửa tiếp khách.",
		&"en": "While Shrine Incense (DP2) light is RED, the basement seal is broken — open for no one.",
	},
	&"RULE_FAST_KNOCK_FAKE": {
		&"vi": "Cư dân thật chỉ gõ nhịp đều — kẻ nện cửa sắt dồn dập liên hồi là GIẢ.",
		&"en": "Real residents knock steadily — frantic pounding on the iron door is ALWAYS FAKE.",
	},
	&"RULE_CH2_SHADOW": {
		&"vi": "Luôn liếc kênh CH-2 (Hành Lang): kẻ đứng gõ cửa mà KHÔNG có bóng trên CH-2 là MA.",
		&"en": "Always check CH-2 (Hallway): a visitor at the door with NO figure on CH-2 is a PHANTOM.",
	},
	&"RULE_SLEEPER_CURSE": {
		&"vi": "Nó đã lẻn qua khe cửa lúc mày gục ngủ. Kẻ gõ cửa tiếp theo CHẮC CHẮN LÀ GIẢ.",
		&"en": "It slipped closer while you nodded off. The next knock at the door is GUARANTEED FAKE.",
	},
	&"LORE_DIARY_0": {
		&"vi": "• [trang cuối sổ trực - nét chữ run của Anh Tuấn]: \"Hôm nay 13/11 đúng giỗ đầu vụ ngập hầm B1. Sau 1 giờ sáng dù nghe đúng giọng tôi trên điện thoại hay ngoài cửa cũng ĐỪNG TIN!\"",
		&"en": "• [Back page of shift log - Tuan's shaky handwriting]: \"Nov 13 — 1st anniversary of the Basement B1 flood. After 1 AM, even if you hear my exact voice on the phone or at the door, DO NOT TRUST IT!\"",
	},
	&"LORE_DI_NAM": {
		&"vi": "• [Lời Dì Năm P.102]: \"Chỗ miếu Ông Địa dưới cầu thang xưa là cửa xuống hầm xe B1 đó con... Đêm bão năm ngoái nước còn chưa rút hết người ta đã đổ bê tông bít sống dưới đó.\"",
		&"en": "• [Auntie Nam, Rm 102]: \"That stairwell shrine sits right over the old Basement B1 hatch... Night of last year's flood, they poured concrete over it before the water was even pumped out.\"",
	},
	&"LORE_CHU_TU": {
		&"vi": "• [Lời Chú Tư Xe Ôm]: \"Hồi 1 giờ sáng chú chạy đầu hẻm thấy thằng Tuấn ca trước bỏ cả dép chạy chân không dưới mưa, miệng cứ lẩm bẩm 'con Thủy dưới hầm trồi lên rồi'...\"",
		&"en": "• [Uncle Tu, Moto-Taxi]: \"Around 1 AM I saw Tuan from the previous shift sprinting barefoot down the rain-soaked alley, muttering 'Thuy from the basement came back up'...\"",
	},
	&"LORE_CHI_LAN": {
		&"vi": "• [Lời Chị Lan P.404]: \"Đêm 13/11 năm ngoái con bé Thủy trực phòng giặt dưới hầm B1 đập cửa thoát hiểm kêu cứu tới bật máu tay, mà chốt sắt bị khóa cứng từ phía phòng bảo vệ...\"",
		&"en": "• [Ms. Lan, Rm 404]: \"On Nov 13 last year, young Thuy in the B1 laundry room clawed the escape door until her fingers bled—someone had bolted it from the guard room side...\"",
	},
	&"LORE_SV_BK": {
		&"vi": "• [Lời Nam SV Bách Khoa]: \"Em mở hộp cáp kỹ thuật đo thử rồi anh: bảng mạch chỉ ghi 4 kênh cam nhưng có tới 5 sợi đồng trục — sợi cáp âm [-13.4 MHz] đâm thẳng xuống dưới lớp bê tông gầm cầu thang!\"",
		&"en": "• [Nam, Polytech Student]: \"I traced the junction box upstairs: 4 camera channels on paper, yet 5 coaxial lines in the conduit—the 5th [-13.4 MHz] line runs straight under the stairwell concrete!\"",
	},
	&"LORE_HOANG": {
		&"vi": "• [Lời Hoàng Gymer]: \"Mỗi lần nhang dưới cầu thang tắt là nước đen hôi mùi bùn cống lại rỉ lên từ khe gạch hành lang... Cầm đèn pin rọi thẳng vào vũng nước đó nó mới chịu rút xuống!\"",
		&"en": "• [Hoang Gymer]: \"Every time the stairwell incense dies, foul black silt water oozes up between the floor tiles... Shine your flashlight beam straight onto the puddle to force it back down!\"",
	},
	&"LORE_MUDDY_LOG": {
		&"vi": "• [BIÊN BẢN CŨ DÍNH BÙN 13/11/1997]: Lệnh viết tay đóng dấu Tổ Trưởng Ban Quản Lý: \"Khóa chết chốt hầm B1 tránh ngập máy phát điện tầng trệt. Tuyển gấp bảo vệ thời vụ trực thế đêm 13/11 hằng năm.\"",
		&"en": "• [MUD-STAINED LOG, NOV 13 1997]: Signed order by the Building Chief: \"Bolt Basement B1 shut to save the ground generator. Hire disposable temp guards to cover every Nov 13 night shift.\"",
	},
}

const POST_OPEN_VOICE := {
	&"di_nam": [&"LORE_DI_NAM",
		"Dì Năm: \"Cảm ơn con nghen... Con nhớ giữ ba nén hương chỗ miếu cầu thang đừng để tắt, dưới lớp xi măng đó là miệng hầm B1 bị trám kín đêm ngập lũ năm ngoái đó...\"",
		"Auntie Nam: \"Bless you, son... Keep those three incense sticks burning at the stairs. Right beneath that concrete patch lies the Basement B1 hatch they sealed over during last year's flood...\""],
	&"chu_tu": [&"LORE_CHU_TU",
		"Chú Tư: \"Đội ơn chú em! Mà nãy chú thấy thằng Tuấn ca trước bỏ chạy chân không ngoài đầu hẻm mưa, mặt cắt không còn giọt máu lẩm bẩm 'con Thủy dưới hầm lên rồi'...\"",
		"Uncle Tu: \"Much obliged, kid! Say, I just saw Tuan from the earlier shift running barefoot in the pouring rain, pale as chalk, muttering 'Thuy from the basement is coming up'...\""],
	&"chi_lan": [&"LORE_CHI_LAN",
		"Chị Lan: \"Hú hồn cảm ơn em... Đêm nay đúng giỗ đầu bé Thủy kẹt dưới hầm giặt B1 năm ngoái đó, ai đó đã khóa chốt cửa thoát hiểm từ phía phòng bảo vệ này nè...\"",
		"Ms. Lan: \"Thank goodness... Tonight marks one year since poor Thuy drowned in the B1 laundry room. Someone bolted the basement escape hatch from inside this guard booth...\""],
	&"sv_bach_khoa": [&"LORE_SV_BK",
		"Nam SV Bách Khoa: \"Cảm ơn anh! À nãy em đo hộp cáp thấy có sợi cáp đồng thứ 5 không ghi trên sơ đồ — nó chạy âm [-13.4 MHz] xuyên thẳng xuống dưới nền bê tông miếu thờ!\"",
		"Nam (Polytech): \"Thanks bro! By the way, I traced a 5th unmarked coaxial cable in the riser—carrying a [-13.4 MHz] signal straight down beneath the stairwell shrine concrete!\""],
	&"hoang_gymer": [&"LORE_HOANG",
		"Hoàng Gymer: \"Cảm ơn ông anh! Nhớ canh bát nhang cầu thang nha, nó mà tắt là nước bùn dưới hầm trào lên sàn liền — lấy đèn pin rọi thẳng vô vũng nước nó mới lặn xuống!\"",
		"Hoang Gymer: \"Thanks man! Watch the stairwell incense—if it goes out, black basement water bubbles up through the tiles. Hit the puddle with your flashlight beam to drive it back down!\""],
	&"anh_hau": [&"LORE_DIARY_0",
		"Anh Hậu Shipper: \"Gửi anh ly cà phê sữa đá cho tỉnh ngủ! Nãy em giao đơn cuối thấy sổ trực trên bàn anh có kẹp tờ giấy viết vội của anh Tuấn ca trước đó, mở coi kỹ nha!\"",
		"Hau (Delivery): \"Brought you an iced milk coffee to stay sharp! Saw Tuan slipped a frantic handwritten warning into the back of your desk logbook earlier—better read it!\""],
	&"em_minh": [&"LORE_DI_NAM",
		"Em Minh SV: \"Em cảm ơn anh bảo vệ ạ! Khuya nay dưới sàn tầng trệt lạnh buốt như có nước ngầm bên dưới... Anh đừng mở cửa nếu chưa soi bóng trên kênh CH-2 nhé!\"",
		"Minh (Student): \"Thank you so much! The ground floor tiles feel freezing tonight, like floodwater is pressing underneath... Never unlock the door without checking CH-2 first!\""],
}
