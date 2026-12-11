"""Phase P7: Live Playtest Bugfixes, Deep Tactile/Bounds/Cursor Polish & Tactical Convex Mirror Upgrade."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P7",
    "order": 7,
    "name": "Live Playtest Bugfixes, Anti-Void Bounds, Cursor Guarantee & Tactical Mirror Upgrade",
    "goal": "Xu ly triet de toan bo phan hoi playtest thuc te cua Bill: (1) Tuong tac truc tiep Phich Nuoc Rang Dong (ThermosInteract), Den Ban Xanh (LampInteract), den dinh vi Cong Tac Tuong & xoa xung dot Chuot Trai double-toggle/tat nham den pin; (2) Xoa vinh vien loi bi day xuyen tuong ra khoang khong toi den (khep bien 5 vung san + cua luoi sat khoa cau thang lau 2) & dam bao 100% hien con tro chuot o Ending/Pause/Menu; (3) Nang cap Guong Cau Loi thanh cong cu sinh ton chien thuat (2 guong tam mat + Phan Quang Den Pin Qua Guong day lui The Drowned + Vung Nuoc Den Layer 1 + Nhip chop den pin canh bao 1.35s).",
    "gate": "Full regression P1..P7 + Visual Sheet P7 + Bill choi thu xac nhan muot ma 100%!",
    "armed": True,
}

TASKS = [
    T("T-P7-01", "Fix Thermos Rang Dong, Desk Lamp, Wall Switch Locator & Left-Click Double-Toggle", "P7", 1, "M",
      deps=["T-P6-12"],
      owns=[
          "scenes/prefabs/security_desk.tscn",
          "scripts/diegetic_desk.gd",
          "scripts/player_controller.gd",
          "scripts/hud_controller.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Them ThermosInteract truc tiep tren Kettle (H02_ThermosRangDong) cho phep xach phich/dat phich/rot tra tu giay dau tien; them LampInteract bat/tat Den Ban Xanh (DeskLamp); them den LED dinh vi cam tren Cong Tac Tuong trong bong toi; bo khoi MOUSE_BUTTON_LEFT trung lap trong PlayerController._input de Chuot Trai & [E] deu tuong tac don nhip khong double-toggle va khong tat nham den pin ([F] chuyen biet cho Den Pin); tat ChairInteract khi dang SEATED va mo rong tam voi ban truc len 2.05m.",
      criteria=[
          C("Regression P6 Tactile Props & P1 Player PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_tactile_props.gd"], name="test_p7_01_props", expect="PASS:")),
          C("Regression P1 Player PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p1_player.gd"], name="test_p7_01_player", expect="PASS:")),
      ]),

    T("T-P7-02", "Eliminate Out-of-Bounds Dark Void Clip & Guarantee Visible Mouse Cursor on UI/Endings", "P7", 2, "M",
      deps=["T-P7-01"],
      owns=[
          "scripts/jumpscare_director.gd",
          "scripts/player_controller.gd",
          "scripts/ending_screen.gd",
          "scripts/pause_menu.gd",
          "scripts/main_menu.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Xoa lenh gan truc tiep global_position xuyen tuong trong JumpscareDirector._choreo_drowned; bo sung clamp_to_valid_map_bounds() khep chat 5 vung san noi that trong PlayerController._physics_process + dung Cua Luoi Sat Khoa Cau Thang Lau 2 co collider & thoai phan hoi; khoa hai chieu Input.mouse_mode = MOUSE_MODE_VISIBLE va SubViewportContainer.mouse_filter khi EndingScreen / PauseMenu / MainMenu hien thi de chuot luon bam duoc 100%.",
      criteria=[
          C("Regression P6 Scares & No-Void Knockback PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_scares_audio.gd"], name="test_p7_02_scares", expect="PASS:")),
          C("Live E2E Autoplay & 4 Endings PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_e2e_autoplay.gd", "-Live", "-TimeoutSec", "90"], name="test_p7_02_e2e", expect="E2E_ALL_PASS")),
      ]),

    T("T-P7-03", "Tactical Dual Convex Mirrors, Mirror Flashlight Bounce Repel, Wet Puddles & 1.35s Sputter Grace", "P7", 3, "M",
      deps=["T-P7-02"],
      owns=[
          "scenes/prefabs/convex_mirror.tscn",
          "shaders/convex_mirror.gdshader",
          "scripts/drowned_stalker.gd",
          "scripts/player_controller.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Ha & phong to Guong Cau Loi #1 ngay tam mat phia tren Binh Nuoc Sanh Cho (320x320 sang ro) + lap them Guong Cau Loi #2 o goc cua Nga Ba / Nha Xe DP1; bo sung co che chu dong PHAN QUANG DEN PIN QUA GUONG (roi den pin vao guong 0.5s hat chup sang day lui The Drowned +2 buoc ma khong can quay lung); them Vung Nuoc Den (Layer 1) duoi chan The Drowned va nhip den pin chop canh bao 1.35s truoc khi vo.",
      criteria=[
          C("Regression P3 Deduction & Drowned PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_deduction.gd"], name="test_p7_03_p3", expect="PASS:")),
          C("Regression P6 Deduction & 8-Node Stalker PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_deduction_stalker.gd"], name="test_p7_03_p6", expect="PASS:")),
      ]),

    T("T-P7-04", "Comprehensive Playtest Polish Verification Suite, Visual Sheet P7 & Full P1..P7 Audit", "P7", 4, "M",
      deps=["T-P7-03"],
      new=["tests/test_p7_playtest_polish.gd", "tools/capture_p7_polish.gd"],
      owns=[
          "tools/qa_quality_gate.gd",
          "tools/capture_views.gd",
          "DOGFOOD_LOG.md",
      ],
      work="Viet bo test chuyen sau test_p7_playtest_polish.gd kiem chung ThermosInteract, LampInteract, single-fire click, Mouse Cursor VISIBLE o Ending/Pause/Menu, 0% out-of-bounds void clip o moi goc phong, Mirror Flashlight Bounce Repel, Vung Nuoc Layer 1 & 1.35s Clutch Grace; chup va soi truc quan sheet_P7_POLISH.png + chay full audit P1..P7 xanh 100%.",
      criteria=[
          C("Comprehensive P7 Playtest Polish Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p7_playtest_polish.gd"], name="test_p7_suite", expect="PASS:")),
          C("Full V4 Map/CCTV/7-NPC Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p7_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    T("T-P7-05", "Refine Mirror Glare Ring Clarity & T-Junction Mirror +45-Deg South Facing", "P7", 5, "S",
      deps=["T-P7-04"],
      owns=[
          "shaders/convex_mirror.gdshader",
          "scripts/drowned_stalker.gd",
          "scenes/apartment_shift.tscn",
          "tools/capture_p7_polish.gd",
      ],
      work="Chuyen hieu ung flash_glare tren convex_mirror.gdshader thanh vien chop phan quang sac net quanh ria guong (khong phu trang tam guong lam che mat hinh The Drowned khi dang bat den pin nhin guong) va xoay JunctionMirror +45 do nhin thang doc truc hanh lang chinh.",
      criteria=[
          C("Regression P7 Playtest Polish Suite PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p7_playtest_polish.gd"], name="test_p7_05_suite", expect="PASS:")),
      ]),

    gate_task("P7", 6, "Full regression P1..P7 + Playtest Bugs Fixed & Tactical Convex Mirror Upgrade 100% PASS — Bill choi thu va duyet!"),
]
