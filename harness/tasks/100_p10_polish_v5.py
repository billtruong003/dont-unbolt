"""Phase P10: MinionsArt Smooth Ink/Noise Outline, 3D Digital Watch (2 Bars: Wake + Fear) & Madness Haze, 3D Evidence Shelf & 360 Inspector, Ending 4 (Insanity) & 2-Page 6-Ending Storyteller."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P10",
    "order": 10,
    "name": "v5.0 Master Experience: MinionsArt Smooth Ink Outline, 3D Digital Watch + Fear/Madness VFX, 3D Evidence Shelf & 360 Inspector, 2-Page 6 Endings",
    "goal": "Hoan thien trai nghiem v5.0: (1) MinionsArt Smooth Ink/Noise Outline (cull_disabled + Z-Offset + Baked Smooth Averaged Normals + Performance Benchmark); (2) Dong Ho Dien Tu 3D H15_DigitalWatch_90s.glb tren co tay trai voi 2 thanh Tinh Tao + Hoang So (0..100%) va VFX Mo Ho Sap Phat Dien (Madness Haze); (3) Ke Go Vat Chung 3D H16_EvidenceShelf_VN.glb trong Phong Truc + Trinh Soi Vat Chung 3D Xoay 360 do truoc mat (phu de duoi, auto-load EV_01..12.glb voi fallback placeholder); (4) Ending 4 Phat Dien + Truyen Ket Cuc 2 Trang cho ca 6 Ending + bo dem [X/6 ENDING]; (5) 3 Hoi Cao Trao trong ca dem va kiem chung da phuong thuc P10.",
    "gate": "Full regression P1..P10 + MinionsArt Outline + 3D Watch/Fear + 3D Evidence Shelf/Inspector + 2-Page 6 Endings 100% PASS — Bill choi thu va duyet!",
    "armed": True,
}

TASKS = [
    T("T-P10-01", "MinionsArt Smooth Ink/Noise Outline Shader, Baked Smooth Averaged Normals & Performance Benchmark", "P10", 1, "M",
      deps=["T-P9-06"],
      new=[
          "scripts/smooth_outline_baker.gd",
          "tests/test_p10_minions_outline.gd",
          "tools/capture_p10_outline.gd",
      ],
      owns=[
          "shaders/hover_outline.gdshader",
          "scripts/interactable.gd",
          "assets/models_v4/props/evidence/**",
      ],
      work="Xay dung bo bake Smooth Averaged Normals (SmoothOutlineBaker) gom dinh trung toa do de trung binh phap tuyen luu cache 1 lan duy nhat; nang cap shaders/hover_outline.gdshader theo ky thuat MinionsArt (cull_disabled + Clip-Space Z-Offset day sau camera + procedural ink noise modulation); do benchmark hieu nang < 0.2ms/frame va chup Live Vulkan doi chieu qa_artifacts/sheet_P10_OUTLINE.png.",
      criteria=[
          C("MinionsArt Smooth Normal Bake, Ink Outline & Performance Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_minions_outline.gd"], name="test_p10_01_out", expect="PASS:")),
          C("Regression P9 Hover Outline PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_hover_outline.gd"], name="test_p10_01_p9h", expect="PASS:")),
      ]),

    T("T-P10-02", "3D Digital Watch (H15_DigitalWatch_90s.glb), Dual Survival Bars (Wake + Fear) & Madness Haze VFX", "P10", 2, "L",
      deps=["T-P10-01"],
      new=[
          "scripts/watch_3d_controller.gd",
          "tests/test_p10_watch_fear.gd",
      ],
      owns=[
          "autoload/EventBus.gd",
          "autoload/GameState.gd",
          "autoload/ShaderDirector.gd",
          "shaders/drowsy_eyelids.gdshader",
          "scripts/hand_viewmodel.gd",
          "scripts/player_controller.gd",
          "scripts/hud_controller.gd",
          "scripts/jumpscare_director.gd",
          "scripts/tea_cigarette_controller.gd",
          "scripts/event_director.gd",
      ],
      work="Gan model 3D H15_DigitalWatch_90s.glb len co tay trai HandViewmodel khi giu [TAB], dan man hinh LCD SubViewport live len WatchScreenQuad hien thi Gio + Thanh Tinh Tao (Wake) + Thanh Hoang So (Fear 0..100%); tang Fear khi dinh Jumpscare/Near-Miss/NegCoord va giam khi hut Thuoc La/ngoi Phong Truc sang; nang cap shader drowsy_eyelids.gdshader them Madness Haze mo mo ho ho 2 bong khi Fear >= 45..95%; Fear >= 100% kich hoat Ending 4 Phat Dien.",
      criteria=[
          C("3D Digital Watch, Fear Meter & Madness Haze VFX Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_watch_fear.gd"], name="test_p10_02_wf", expect="PASS:")),
          C("Regression P2 GameState & P6 UI Voice PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_gamestate.gd"], name="test_p10_02_p2", expect="PASS:")),
      ]),

    T("T-P10-03", "3D Evidence Shelf (H16_EvidenceShelf_VN.glb) in SafeRoom & 360-Degree 3D Evidence Inspector", "P10", 3, "M",
      deps=["T-P10-02"],
      new=[
          "scripts/evidence_inspector_3d.gd",
          "scripts/evidence_shelf_3d.gd",
          "tests/test_p10_shelf_inspector.gd",
      ],
      owns=[
          "data/evidence_catalog.gd",
          "scripts/evidence_manager.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Dat model 3D H16_EvidenceShelf_VN.glb sat vach phai Phong Truc (SafeRoom/EvidenceShelf), tu dong xep cac vat chung 3D da nhat len 3 tang ke (tu load EV_01..EV_12.glb neu co file, tam dung khoi 3D cube/sphere mau rieng trong luc cho Session 3D); xay dung Trinh Soi Vat Chung 3D xoay 360 do truoc mat (keo chuot xoay, lan chuot zoom, phu de retro ke chuyen ben duoi, giam toc thoi gian 0.20x).",
      criteria=[
          C("3D Evidence Shelf & 360-Degree 3D Inspector Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_shelf_inspector.gd"], name="test_p10_03_sh", expect="PASS:")),
          C("Regression P9 Evidence Collection PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_evidence_collection.gd"], name="test_p10_03_p9ev", expect="PASS:")),
      ]),

    T("T-P10-04", "Ending 4 (Insanity), 2-Page Storytelling for All 6 Endings & Persistent [X/6] Ending Tracker", "P10", 4, "M",
      deps=["T-P10-03"],
      new=[
          "tests/test_p10_endings_2page.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/ending_screen.gd",
          "scenes/ui/ending_screen.tscn",
          "scripts/main_menu.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Bo sung Ending 4 (insane — Phat Dien khi Hoang So 100%) va nang cap toan bo 6 Ending (1A, 1B, 1C, 2, 3, 4) thanh Truyen Ket Cuc 2 Trang: Trang 1 ke dien bien sang hom sau cu the -> nut Lat Trang 2 -> Trang 2 ke quyet dinh cua nhan vat & hau qua kem moc do -11 do; sua cau chu 'cuu cu dan' thanh 'mo cua nhan loi khai cu dan that'; luu bo dem [ X / 6 ENDING ] vao user://toadoam_save.cfg va hien tren MainMenu.",
      criteria=[
          C("Ending 4 Insanity & 2-Page 6-Ending Storyteller Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_endings_2page.gd"], name="test_p10_04_end", expect="PASS:")),
          C("Regression P8 Narrative & Endings PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_narrative_endings.gd"], name="test_p10_04_p8", expect="PASS:")),
      ]),

    T("T-P10-05", "3-Act Midnight Escalation Peaks (2:30 AM Power Surge, 3:33 AM CH-0, 4:45 AM Basement Tremor)", "P10", 5, "S",
      deps=["T-P10-04"],
      new=[
          "tests/test_p10_3act_peaks.gd",
      ],
      owns=[
          "scripts/event_director.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Bo sung 3 moc cao trao giua ca dem de ca truc co nhip dien anh ro ret (Hoi 1 -> 2:30 AM Chap dien toan tang & tieng dap cua ham; Hoi 2 -> 3:33 AM Phat song kenh am CH-0 [-13.4 MHz]; Hoi 3 -> 4:45 AM Nap be tong duoi Mieu Tho rung chuyen truoc binh minh), tang chieu sau kich tinh cho moi luot choi.",
      criteria=[
          C("3-Act Midnight Escalation Peaks Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_3act_peaks.gd"], name="test_p10_05_act", expect="PASS:")),
      ]),

    T("T-P10-06", "Phase 10 Multimodal Verification (sheet_P10_MASTER.png, Clip & Full P1..P10 Audit)", "P10", 6, "M",
      deps=["T-P10-05"],
      new=[
          "tools/capture_p10_master.gd",
      ],
      owns=[
          "tools/qa_quality_gate.gd",
      ],
      work="Chup Contact Sheet 9 o Live Vulkan qa_artifacts/sheet_P10_MASTER.png (MinionsArt Smooth Ink Outline, 3D Digital Watch 2 thanh tren co tay, VFX Mo Ho Madness Haze, Ke Go Vat Chung 3D trong SafeRoom, Trinh Soi Vat Chung 3D xoay 360 do + phu de duoi, Ending 4 Phat Dien Trang 1 & Trang 2, MainMenu [X/6 ENDING]) + soi truc quan bang read_file + chay full audit P1..P10 xanh 100%.",
      criteria=[
          C("Live Full V4 Map/CCTV/NPC Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p10_final", expect="ALL_QUALITY_GATES_PASS")),
          C("Regression P8 Complete E2E PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_overhaul_e2e.gd"], name="test_p10_06_p8", expect="PASS:")),
      ]),

    gate_task("P10", 7, "Full regression P1..P10 + MinionsArt Ink Outline + 3D Digital Watch/Fear/Madness + 3D Evidence Shelf & 360 Inspector + 2-Page 6 Endings 100% PASS — Bill choi thu va duyet!"),
]
