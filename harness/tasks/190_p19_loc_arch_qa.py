"""Phase P19: Localization Architecture & Final QA - key dedupe, dynamic input placeholders, regression across languages/difficulties/endings, release v6.2."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P19",
    "order": 19,
    "name": "Localization Architecture & Final QA (Dedupe, Input Placeholders, Full Playthrough, Release v6.2)",
    "goal": "Dua localization ve kien truc ben vung va chot ban phat hanh: (1) Gop/xoa key trung; (2) Hướng dan dung placeholder theo action (khong cung [E]/[F]) tu doi theo remap/tay cam; (3) Test chong chuoi bi roi ve sai ngon ngu va %% sai; (4) Playthrough tu dong moi ngon ngu x do kho x ending; (5) Export v6.2, push GitHub, bo Itch.io kit VI/EN cap nhat.",
    "gate": "Full regression P19 + 2-language playthrough + Release v6.2 PASS - Bill choi thu va duyet phat hanh!",
    "armed": True,
}

TASKS = [
    T("T-P19-01", "Dedupe & Retire Duplicate/Legacy Localization Keys", "P19", 1, "M",
      deps=["T-P18-09"],
      new=[
          "tools/audit_loc_keys.py",
          "tests/test_p19_loc_keys.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "scripts/diegetic_desk.gd",
          "scripts/hud_controller.gd",
          "scripts/jumpscare_director.gd",
          "scripts/drowned_stalker.gd",
          "scripts/visual_voice_box.gd",
      ],
      work="tools/audit_loc_keys.py liet ke key trung nghia (GUARD_SPEAKER vs SPEAKER_GUARD, PROMPT_LAMP_OFF vs DESK_LAMP_OFF, PROMPT_FLASK_TAKE vs DESK_THERMOS_CARRY...) va key khong con duoc dung; gop ve 1 key chuan, xoa key chet; test khong con key mo coi / trung.",
      criteria=[
          C("No Duplicate/Orphan Loc Keys Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p19_loc_keys.gd"], name="test_p19_01_keys", expect="PASS:")),
          C("Regression P13 Localization Sweep PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_localization_sweep1.gd"], name="test_p19_01_p13", expect="PASS:")),
      ]),

    T("T-P19-02", "Dynamic Input Placeholders in Notebook, Tutorial & Death Hints", "P19", 2, "M",
      deps=["T-P19-01"],
      new=[
          "tests/test_p19_input_placeholders.gd",
      ],
      owns=[
          "scripts/note_overlay.gd",
          "scripts/ftue_phone.gd",
          "scripts/ending_screen.gd",
          "scripts/keycap_prompt_ui.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
      ],
      work="Thay [E]/[R]/[F]/[H]/[Q]/[A-D] viet cung trong so tay, huong dan, goi y khi chet bang placeholder {interact},{reject_visitor},{flashlight}... duoc resolve theo binding hien tai (ban phim/tay cam/remap) luc hien thi.",
      criteria=[
          C("Input Placeholders Resolve Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p19_input_placeholders.gd"], name="test_p19_02_input", expect="PASS:")),
          C("Regression P15 Keycap UI PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_keycap_ui.gd"], name="test_p19_02_p15", expect="PASS:")),
      ]),

    T("T-P19-03", "Language Leak & Format Guards (VI Text in EN, Placeholder Parity, %% Handling)", "P19", 3, "S",
      deps=["T-P19-02"],
      new=[
          "tests/test_p19_language_guards.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "data/npc_catalog.gd",
          "data/evidence_catalog.gd",
          "scripts/ending_screen.gd",
      ],
      work="Test quet: moi chuoi EN khong chua ky tu co dau tieng Viet; moi cap VI/EN co cung so/thu tu placeholder %d %s {x}; khong chuoi nao hien 2 dau % khi in thang len Label; moi NPC va vat chung co du truong EN (khong roi ve VI).",
      criteria=[
          C("Language Leak & Format Guards Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p19_language_guards.gd"], name="test_p19_03_guard", expect="PASS:")),
      ]),

    T("T-P19-04", "Automated Playthrough Matrix (VI/EN x Easy/Normal/Hard x Endings)", "P19", 4, "M",
      deps=["T-P19-03"],
      new=[
          "tests/test_p19_playthrough_matrix.gd",
      ],
      owns=[
          "tests/test_p4_e2e_autoplay.gd",
          "tests/test_p8_overhaul_e2e.gd",
      ],
      work="Chay tu dong ca truc nhanh qua cac to hop ngon ngu x do kho, ep cac ending 1A/1B/1C(day du + mot phan)/2/3/4 va xac nhan khong co SCRIPT ERROR, khong chuoi khoa/VI-leak o EN, khong ket (softlock) FTUE.",
      criteria=[
          C("Playthrough Matrix Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p19_playthrough_matrix.gd"], name="test_p19_04_matrix", expect="PASS:")),
          C("Regression P4 E2E Autoplay PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_e2e_autoplay.gd"], name="test_p19_04_p4", expect="PASS:")),
      ]),

    T("T-P19-05", "Final Live QA, Release v6.2 ZIP, GitHub Push & Itch.io Kit Refresh", "P19", 5, "M",
      deps=["T-P19-04"],
      new=[
          "tools/capture_p19_final.gd",
      ],
      owns=[
          "export_presets.cfg",
          "tools/build_itch_kit.py",
      ],
      work="Chup sheet_P19.png (VI va EN, scale thap), export DontUnbolt v6.2 Win64 Release ZIP, smoke-test exe, cap nhat Itch.io kit VI/EN va push len GitHub.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p19_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P19", 6, "Localization Architecture & Final QA + Release v6.2 PASS - Bill duyet phat hanh!"),
]
