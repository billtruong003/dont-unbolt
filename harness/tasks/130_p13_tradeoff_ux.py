"""Phase P13: Core Trade-off Loop, 24-Min Shift, Diegetic UX & Full VI/EN Localization Sweep #1."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P13",
    "order": 13,
    "name": "Core Trade-off Loop, 24-Min Shift, Diegetic UX & Full VI/EN Localization Sweep #1",
    "goal": "Sua triet de chien thuat duoi-het-va-mac-ke: (1) Keo dai 1 dem 00:00-06:00 len ~24 phut thuc voi 12-14 luot khach; (2) Kinh te nhang huu han (bo nhang 3D tren ban, cu dan that tiep te); (3) Hau qua that khi mo cho Ke gia / duoi nham cu dan that; (4) Thanh Hoang so khong tu tut trong SafeRoom + hieu ung run tay/nhieu TV; (5) Rui ro khi bo trong choi bao ve ra hanh lang; (6) Diegetic UX (bang den trang thai, bien ban cuoi ca, thong bao ket cuc moi); (7) Quet 100% Localize VI/EN sach chuoi viet cung cu & moi; (8) Telemetry choi thu & QA Vulkan Live + Playtest ZIP.",
    "gate": "Full regression P13 + Core Trade-off Loop + 100% VI/EN Localization Sweep #1 + Live Vulkan verification & Playtest ZIP PASS — Bill & Duy choi thu duyet!",
    "armed": True,
}

TASKS = [
    T("T-P13-01", "Extend 1-Night Shift to ~24 Minutes (1440s) with Weighted Hourly Pacing & 12-14 Visitors", "P13", 1, "M",
      deps=["T-P12-05"],
      new=[
          "tests/test_p13_shift_pacing.gd",
      ],
      owns=[
          "data/shift_config.gd",
          "autoload/GameState.gd",
          "scripts/event_director.gd",
          "tests/test_p2_gamestate.gd",
      ],
      work="Nang tong thoi luong 1 dem (00:00-06:00) len 1440s (~24 phut thuc) voi phan bo trong so theo gio (0-1h: 5p, 1-2h: 4p, 2-3h: 4p, 3-4h: 4p, 4-6h: 7p), dieu chinh nhip khach go cua len ~12-14 luot/ca va cap nhat test_p2_gamestate.gd.",
      criteria=[
          C("24-Min Shift Pacing & Visitor Schedule Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_shift_pacing.gd"], name="test_p13_01_sp", expect="PASS:")),
          C("Regression P2 GameState Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_gamestate.gd"], name="test_p13_01_p2", expect="PASS:")),
      ]),

    T("T-P13-02", "Finite Incense Economy (Visible 3D Desk Bundle + Real Resident Supply Drops)", "P13", 2, "M",
      deps=["T-P13-01"],
      new=[
          "tests/test_p13_incense_economy.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/defense_manager.gd",
          "scenes/prefabs/defense_incense.tscn",
          "scripts/door_controller.gd",
          "scenes/prefabs/security_desk.tscn",
      ],
      work="Gioi han nhang khoi dau 1-2 bo hien thi truc quan dang 3D tren ban bao ve va ngan dan theo tung nen chay; khi mo cua cho cu dan that, ho dat truc tiep bo nhang / cau chi / ly ca phe len ban kem am thanh ro rang.",
      criteria=[
          C("Finite Incense & Resident Supply Drop Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_incense_economy.gd"], name="test_p13_02_ie", expect="PASS:")),
      ]),

    T("T-P13-03", "Real Door Decision Consequences (Mimic Sabotage & Wrongful Rejection Escalation)", "P13", 3, "M",
      deps=["T-P13-02"],
      new=[
          "tests/test_p13_door_consequences.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/door_controller.gd",
          "scripts/event_director.gd",
          "scripts/defense_manager.gd",
          "scenes/prefabs/defense_breaker.tscn",
      ],
      work="Mo cua cho Ke gia gay pha hoai tai nguyen thuc su (thoi tat nhang, sap cau dao, hat do tra) thay vi chi hu suong; duoi nham cu dan that lam mat nguon tiep te va tang nguy co bi thay the quay lai thanh Ke gia.",
      criteria=[
          C("Door Decision Consequences Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_door_consequences.gd"], name="test_p13_03_dc", expect="PASS:")),
      ]),

    T("T-P13-04", "Meaningful Fear System (No Passive SafeRoom Drain, Tremor/Static Penalties & Relief Trade-offs)", "P13", 4, "M",
      deps=["T-P13-03"],
      new=[
          "tests/test_p13_fear_system.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/player_controller.gd",
          "scripts/hand_viewmodel.gd",
          "scripts/radar_controller.gd",
          "scripts/tea_cigarette_controller.gd",
          "tests/test_p10_watch_fear.gd",
          "tests/test_p4_tempo.gd",
      ],
      work="Bo co che tu tut Fear (-1.1/s) trong SafeRoom; Hoang so cao gay run tay/den pin chop tat, TV nhieu nang va meo giong; thuoc la va tra chi hoi tung phan kem danh doi (ho khu khu / khoi che man hinh CRT).",
      criteria=[
          C("Meaningful Fear & Relief Trade-off Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_fear_system.gd"], name="test_p13_04_fs", expect="PASS:")),
      ]),

    T("T-P13-05", "Risky Hallway Exploration (Unguarded Booth Infiltration, Resident Walk-off & Hallway Fear)", "P13", 5, "M",
      deps=["T-P13-04"],
      new=[
          "tests/test_p13_hallway_risk.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/player_controller.gd",
          "scripts/event_director.gd",
          "scripts/door_controller.gd",
      ],
      work="Khi bo trong choi bao ve ra hanh lang: Ke gia co the len vao tron duoi gam ban / sau ke vat chung, cu dan that go khong ai mo se bo di + tang khieu nai, va Hoang so tang lien tuc khi dung ngoai hanh lang.",
      criteria=[
          C("Risky Hallway & Booth Infiltration Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_hallway_risk.gd"], name="test_p13_05_hr", expect="PASS:")),
      ]),

    T("T-P13-06", "Diegetic UX Layer (Wall Status LED Panel, Consequence Voice & End-of-Shift Report + New Ending Banner)", "P13", 6, "M",
      deps=["T-P13-05"],
      new=[
          "scripts/status_led_panel.gd",
          "tests/test_p13_diegetic_ux.gd",
      ],
      owns=[
          "scenes/apartment_shift.tscn",
          "scripts/hud_controller.gd",
          "scripts/ending_screen.gd",
          "autoload/GameState.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
      ],
      work="Them bang den LED trang thai tren tuong (Cau dao, Nhang, Cua) nhin ro tu ghe ngoi; them loi lam bam giai thich nguyen nhan hau qua; them Bien ban cuoi ca (so luot dung/sai, ai bi duoi oan, nguyen nhan thua) + banner NEW ENDING UNLOCKED (X/6).",
      criteria=[
          C("Diegetic UX, Wall LED & End-of-Shift Report Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_diegetic_ux.gd"], name="test_p13_06_ux", expect="PASS:")),
      ]),

    T("T-P13-07", "Full VI/EN Localization Sweep #1 (Audit & Migrate All Legacy Hardcoded Strings + All P13 Strings)", "P13", 7, "M",
      deps=["T-P13-06"],
      new=[
          "tests/test_p13_localization_sweep1.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "scripts/door_controller.gd",
          "scripts/evidence_shelf_3d.gd",
          "scripts/main_menu.gd",
          "scripts/event_director.gd",
          "scripts/ftue_phone.gd",
          "scripts/ending_screen.gd",
          "scripts/hud_controller.gd",
          "scenes/prefabs/iron_door.tscn",
          "scenes/prefabs/water_cooler.tscn",
          "scenes/prefabs/convex_mirror.tscn",
          "scenes/prefabs/defense_breaker.tscn",
          "scenes/prefabs/defense_incense.tscn",
          "scenes/prefabs/security_desk.tscn",
          "scenes/prefabs/crt_rig.tscn",
          "tests/test_p8_loc_diff.gd",
      ],
      work="Di doi toan bo chuoi tieng Viet viet cung con sot o cac file cu (door_controller, evidence_shelf_3d, main_menu Credits, event_director, ftue_phone) va toan bo chuoi moi P13 sang LocData/LocStoryData (100% VI tu nhien + 100% EN tu nhien) kem test tu dong quet 0 hardcoded string & 100% parity.",
      criteria=[
          C("Full VI/EN Localization Sweep #1 & Zero-Hardcoded Audit PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_localization_sweep1.gd"], name="test_p13_07_loc", expect="PASS:")),
          C("Regression P12 Localization Clean Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p12_localization_clean.gd"], name="test_p13_07_p12", expect="PASS:")),
      ]),

    T("T-P13-08", "Local Playtest Telemetry Logger (user://playtest_telemetry.json)", "P13", 8, "S",
      deps=["T-P13-07"],
      new=[
          "scripts/playtest_telemetry.gd",
          "tests/test_p13_telemetry.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/player_controller.gd",
          "scripts/radar_controller.gd",
          "scripts/door_controller.gd",
      ],
      work="Ghi nhan cac chi so choi thu nhe vao user://playtest_telemetry.json (thoi gian dung day lan dau, lan dau dung TV, ty le duoi het khach, nguyen nhan thua) de doc so lieu that khi test.",
      criteria=[
          C("Local Playtest Telemetry Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_telemetry.gd"], name="test_p13_08_tel", expect="PASS:")),
      ]),

    T("T-P13-09", "Live Vulkan Verification (sheet_P13.png) & Export Playtest ZIP", "P13", 9, "M",
      deps=["T-P13-08"],
      new=[
          "tools/capture_p13_live.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup Live Vulkan sheet_P13.png kiem chung bo nhang 3D, bang den LED, Bien ban cuoi ca (VI & EN), chay QA Quality Gate va dong goi lai DontUnbolt.exe + Playtest ZIP.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p13_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P13", 10, "Core Trade-off Loop, 24-Min Shift, Diegetic UX & Full VI/EN Localization Sweep #1 PASS — Bill duyet!"),
]
