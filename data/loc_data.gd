class_name LocData
extends RefCounted

const STRINGS := {
	&"GAME_TITLE": {
		&"vi": "ĐỪNG MỞ CỬA CHO CHÚNG",
		&"en": "DON'T UNBOLT",
	},
	&"GAME_SUBTITLE": {
		&"vi": "CA TRỰC ĐÊM LÔ C — CHUNG CƯ HOÀNG HÔN (13.11.1998)",
		&"en": "BLOCK C NIGHT WATCH — TWILIGHT APT (NOV 13, 1998)",
	},
	&"MENU_PLAY": {
		&"vi": "VÀO CA TRỰC",
		&"en": "START NIGHT SHIFT",
	},
	&"MENU_DIFFICULTY": {
		&"vi": "ĐỘ KHÓ",
		&"en": "DIFFICULTY",
	},
	&"MENU_ENDLESS": {
		&"vi": "CA TRỰC VÔ TẬN",
		&"en": "ENDLESS SHIFT",
	},
	&"MENU_MANUAL": {
		&"vi": "SỔ TAY TRỰC ĐÊM (HƯỚNG DẪN)",
		&"en": "SHIFT MANUAL (HOW TO PLAY)",
	},
	&"MENU_ARCHIVE": {
		&"vi": "HỒ SƠ VẬT CHỨNG",
		&"en": "EVIDENCE ARCHIVE",
	},
	&"MENU_SETTINGS": {
		&"vi": "CÀI ĐẶT BĂNG TỪ",
		&"en": "TAPE SETTINGS",
	},
	&"MENU_LANGUAGE": {
		&"vi": "NGÔN NGỮ: TIẾNG VIỆT",
		&"en": "LANGUAGE: ENGLISH",
	},
	&"MENU_DLC": {
		&"vi": "CHƯƠNG MỞ RỘNG / DLC",
		&"en": "EXPANSIONS / DLC",
	},
	&"MENU_CREDITS": {
		&"vi": "TÁC GIẢ / BILL STUDIO",
		&"en": "CREDITS / BILL STUDIO",
	},
	&"MENU_QUIT": {
		&"vi": "RÚT BĂNG / THOÁT",
		&"en": "EJECT TAPE / QUIT",
	},
	&"MENU_BACK": {
		&"vi": "← QUAY LẠI TỜ BÌA",
		&"en": "← BACK TO COVER",
	},
	&"DIFF_EASY": {
		&"vi": "CA THỬ VIỆC (DỄ - CỐT TRUYỆN)",
		&"en": "PROBATION SHIFT (EASY - STORY)",
	},
	&"DIFF_NORMAL": {
		&"vi": "CA TIÊU CHUẨN (VỪA)",
		&"en": "STANDARD SHIFT (NORMAL)",
	},
	&"DIFF_HARD": {
		&"vi": "CA ĐÊM RẰM (KHÓ - THẾ MẠNG)",
		&"en": "BLOOD MOON SHIFT (HARDCORE)",
	},
	&"DIFF_DESC_EASY": {
		&"vi": "Tỉnh táo tụt chậm 0.55x · Không sập kép · 4 lỗi biên bản · Vừa chill vừa khám phá bí mật hầm B1.",
		&"en": "0.55x fatigue · Never double-faults · 4 strikes allowed · Built for story & atmosphere.",
	},
	&"DIFF_DESC_NORMAL": {
		&"vi": "Nhịp căng thẳng chuẩn · 2 luật đêm · Từ 2:30 AM có sự cố kép · 3 dấu đỏ biên bản.",
		&"en": "Balanced suspense · 2 night rules · Dual faults after 2:30 AM · 3 discipline strikes.",
	},
	&"DIFF_DESC_HARD": {
		&"vi": "3 luật đêm + Bẫy điện thoại · Gió tắt nhang nhanh · Chỉ 2 lỗi là đuổi · Sóng âm trôi gắt!",
		&"en": "3 night rules + Phone traps · Fast incense burnout · 2 strikes = fired · Heavy signal drift!",
	},
	&"SET_MASTER_VOL": {
		&"vi": "ÂM LƯỢNG TỔNG",
		&"en": "MASTER VOLUME",
	},
	&"SET_AMBIENT_VOL": {
		&"vi": "TIẾNG MÔI TRƯỜNG",
		&"en": "AMBIENT VOLUME",
	},
	&"SET_SFX_VOL": {
		&"vi": "HIỆU ỨNG ÂM THANH",
		&"en": "SFX VOLUME",
	},
	&"SET_SCARE_VOL": {
		&"vi": "ÂM LƯỢNG HÙ DỌA",
		&"en": "JUMPSCARE VOLUME",
	},
	&"SET_MOUSE_SENS": {
		&"vi": "ĐỘ NHẠY CHUỘT",
		&"en": "MOUSE SENSITIVITY",
	},
	&"SET_GAMMA": {
		&"vi": "ĐỘ SÁNG ĐÈN HÌNH",
		&"en": "CRT GAMMA",
	},
	&"SET_SHAKE": {
		&"vi": "RUNG ỐNG KÍNH",
		&"en": "CAMERA SHAKE",
	},
	&"PAUSE_TITLE": {
		&"vi": "TẠM DỪNG BĂNG [PAUSE ❚❚]",
		&"en": "TAPE PAUSED [PAUSE ❚❚]",
	},
	&"PAUSE_RESUME": {
		&"vi": "TIẾP TỤC CA TRỰC",
		&"en": "RESUME SHIFT",
	},
	&"PAUSE_RETRY": {
		&"vi": "TUA LẠI ĐẦU CA (12:00 AM)",
		&"en": "REWIND SHIFT (12:00 AM)",
	},
	&"PAUSE_MENU": {
		&"vi": "VỀ BĂNG CHÍNH",
		&"en": "EXIT TO MAIN TAPE",
	},
	&"SIGN_TJUNCTION": {
		&"vi": "← NHÀ XE (DP1) / SẢNH     |     CẦU THANG (DP2) →",
		&"en": "← GARAGE (DP1) / LOBBY    |    STAIRWELL (DP2) →",
	},
	&"HUD_OBJ_DEFAULT": {
		&"vi": "PLAY ▶  SP  •  Trực ca đêm tới 06:00 sáng",
		&"en": "PLAY ▶  SP  •  Survive the night shift until 06:00 AM",
	},
	&"HUD_OBJ_RINGING": {
		&"vi": "PLAY ▶  SP  •  Nhấc máy điện thoại bàn [E]",
		&"en": "PLAY ▶  SP  •  Answer the desk phone [E]",
	},
	&"HUD_OBJ_TUNE_CH1": {
		&"vi": "PLAY ▶  SP  •  Dò nét kênh CH-1 trên màn CRT",
		&"en": "PLAY ▶  SP  •  Tune channel CH-1 clearly on the CRT",
	},
	&"HUD_OBJ_FIRST_KNOCK": {
		&"vi": "PLAY ▶  SP  •  Soi lỗ cửa sắt kiểm tra khách gõ cửa",
		&"en": "PLAY ▶  SP  •  Check the iron door peephole",
	},
	&"HUD_OBJ_FIX_BREAKER": {
		&"vi": "PLAY ▶  SP  •  Cầm đèn pin xuống Nhà Xe kéo cầu dao DP1",
		&"en": "PLAY ▶  SP  •  Take flashlight to Garage & reset breaker DP1",
	},
	&"HUD_OBJ_BOTH_DOWN": {
		&"vi": "REC ● KHẨN: Cả Điện Nhà Xe & Hương Miếu Thờ đều đã TẮT!",
		&"en": "REC ● CRITICAL: Both Garage Power & Shrine Incense are OUT!",
	},
	&"HUD_OBJ_KNOCK": {
		&"vi": "PLAY ▶  SP  •  Có tiếng gõ ngoài cửa sắt phòng trực",
		&"en": "PLAY ▶  SP  •  Someone is knocking at the iron door",
	},
	&"HUD_OBJ_DP1": {
		&"vi": "PLAY ▶  SP  •  Cầu dao tổng dưới Nhà Xe (DP1) vừa sập",
		&"en": "PLAY ▶  SP  •  Garage main breaker (DP1) just tripped",
	},
	&"HUD_OBJ_DP2": {
		&"vi": "PLAY ▶  SP  •  Bát hương cầu thang (DP2) đã tắt — Phong ấn hầm mở!",
		&"en": "PLAY ▶  SP  •  Stairwell incense (DP2) died — Basement seal broken!",
	},
	&"HUD_OBJ_DROWSY": {
		&"vi": "PLAY ▶  SP  •  Cơn buồn ngủ kéo tới — Uống trà / Hút thuốc ngay",
		&"en": "PLAY ▶  SP  •  Eyelids dropping — Drink tea or smoke now",
	},
	&"HUD_HINT_SEATED": {
		&"vi": "[E / Chuột Trái] Tương tác  ·  [SPACE] Đứng dậy  ·  [Giữ TAB] Đồng hồ",
		&"en": "[E / L-Click] Interact  ·  [SPACE] Stand up  ·  [Hold TAB] Wristwatch",
	},
	&"HUD_HINT_CRT": {
		&"vi": "[1-4] Đổi kênh  ·  [Cuộn / A-D] Vặn sóng  ·  [Chuột Phải] Rời màn hình",
		&"en": "[1-4] Channel  ·  [Wheel / A-D] Tune dial  ·  [R-Click] Step back",
	},
	&"HUD_HINT_WALK": {
		&"vi": "[E / Chuột Trái] Tương tác  ·  [F] Đèn pin  ·  [Giữ TAB] Đồng hồ",
		&"en": "[E / L-Click] Interact  ·  [F] Flashlight  ·  [Hold TAB] Wristwatch",
	},
	&"HUD_HINT_PEEP": {
		&"vi": "[Chuột Phải] Rút mắt khỏi lỗ nhìn trộm",
		&"en": "[R-Click] Pull back from peephole",
	},
	&"INTRO_SHOT_1": {
		&"vi": "Chung cư Hoàng Hôn — Lô C. Đêm 13 tháng 11 năm 1998.\nCa trực thử việc đầu tiên: 00:00 – 06:00 sáng.",
		&"en": "Twilight Apartment — Block C. Night of November 13, 1998.\nFirst probationary night shift: 00:00 – 06:00 AM.",
	},
	&"INTRO_SHOT_2": {
		&"vi": "Một năm sau đêm mưa lũ nhấn chìm tầng hầm B1, lối xuống hầm đã bị trát kín xi măng.\nNgười nhận ca chỉ được dặn: tuyệt đối đừng để ba nén hương dưới chân cầu thang tắt.",
		&"en": "One year after stormwaters drowned Basement B1, its stairwell was sealed in concrete.\nNight guards are told just one rule: never let the three incense sticks at the stairs go out.",
	},
	&"INTRO_SHOT_3": {
		&"vi": "Tiền công trả mặt lúc bình minh. Phần còn lại... tự mắt mày chứng kiến.",
		&"en": "Cash paid at dawn. Whatever else knocks tonight... judge with your own eyes.",
	},
	&"INTRO_SKIP": {
		&"vi": "[Giữ SPACE để tua qua đoạn băng mở đầu]",
		&"en": "[Hold SPACE to fast-forward intro tape]",
	},
	&"END_BTN_RETRY": {
		&"vi": "TRỰC LẠI CA ĐÊM",
		&"en": "REPLAY NIGHT SHIFT",
	},
	&"END_BTN_MENU": {
		&"vi": "VỀ BĂNG CHÍNH",
		&"en": "RETURN TO MAIN TAPE",
	},
}
