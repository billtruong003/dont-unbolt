"""Phase P2: GameState, Radar + Toa Do Am, 2 DP & Tra/Thuoc."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P2",
    "order": 2,
    "name": "GameState, Radar + Toa Do Am, 2 DP & Tra/Thuoc",
    "goal": "Hoan thien GameState 3 che do, CRT Monitor + Radar 4 kenh + Toa Do Am, 2 DP (Tu Dien/Bat Huong), Tra Da/May Nuoc/Thuoc Con Ngua va HUD toi gian",
    "gate": "Bill test tay cam giac van Radar CRT, dinh Toa Do Am, uong tra/hut thuoc va chay ra hanh lang gat cau dao",
    "armed": True,
}

TASKS = [
    T("T-P2-01", "GameState.gd (Time, Wakefulness, Complain, 3 Shift Modes, Save)", "P2", 1, "M",
      deps=["T-P1-07"],
      new=["autoload/GameState.gd", "tests/test_p2_gamestate.gd"],
      work="Dong ho 12AM->6AM (600s/120s/endless), wakefulness (-8/p, -12/p tu 4AM, 4 state), complain (>=100 -> madman), luu/doc ky luc endless o user://toadoam_save.cfg.",
      criteria=[
          C("Test decay, state transitions, Sleeper skip, Complain 100%, Endless save PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_gamestate.gd"], name="test_p2_gamestate", expect="PASS:")),
      ]),

    T("T-P2-02", "CRT Shader, RadarController & DioramaStage (SubViewport don)", "P2", 1, "M",
      deps=["T-P1-07"],
      new=[
          "shaders/crt_monitor.gdshader",
          "scripts/radar_controller.gd",
          "scripts/diorama_stage.gd",
          "scenes/prefabs/crt_rig.tscn",
          "tests/test_p2_radar.gd",
      ],
      work="4 Kenh + tan so 0..100, random target & 1-2 vung Toa Do Am (+-3, cach target >=10), clarity -> crt_monitor.gdshader, 4AM drift +-6, trigger >1.5s -> -20 + glitch 12s, 1 SubViewport 320x240 + Weeping Angel.",
      criteria=[
          C("Test 50 seeds, clarity curve, Negative Coord 1.5s, 4AM drift PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_radar.gd"], name="test_p2_radar", expect="PASS:")),
      ]),

    T("T-P2-03", "2 Diem Phong Thu (defense_manager, Tu Dien DP1, Bat Huong DP2)", "P2", 2, "M",
      deps=["T-P2-01"],
      new=[
          "scripts/defense_manager.gd",
          "scenes/prefabs/defense_breaker.tscn",
          "scenes/prefabs/defense_incense.tscn",
          "tests/test_p2_defense.gd",
      ],
      work="DP1 (breaker_panel + can gat + tia lua dien) & DP2 (stone_altar + nhang + khoi). Giu E 2.5s sua day 100%. Giam toc 50% khi co Door Knock. Ca 2 tat >25s -> shrine_keeper fatal.",
      criteria=[
          C("Test decay, 50% slowdown, hold 2.5s repair, 25s dual-down Game Over PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_defense.gd"], name="test_p2_defense", expect="PASS:")),
      ]),

    T("T-P2-04", "Tra Da, May Nuoc Sanh & Bao Thuoc Con Ngua", "P2", 2, "M",
      deps=["T-P2-01"],
      new=[
          "scripts/tea_cigarette_controller.gd",
          "scenes/prefabs/water_cooler.tscn",
          "tests/test_p2_consumables.gd",
      ],
      work="Uong tra (-1 ly, +28 HoT 6s); May nuoc Sanh (giu 4.0s = 2 ly, 2.0..3.9s = 1 ly); Thuoc Con Ngua (3 dieu, +45 ngay + smoke_started(8.0) day smoke_obscure).",
      criteria=[
          C("Test HoT 6s, rot som/day, 3 dieu thuoc & smoke timer PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_consumables.gd"], name="test_p2_consumables", expect="PASS:")),
      ]),

    T("T-P2-05", "HUD Toi Gian & Gan Toan Bo He Thong P2 vao apartment_shift.tscn", "P2", 3, "M",
      deps=["T-P2-02", "T-P2-03", "T-P2-04"],
      new=["scenes/ui/hud.tscn", "scripts/hud_controller.gd"],
      owns=["scenes/apartment_shift.tscn", "scripts/diegetic_desk.gd"],
      work="Gan crt_rig, defense_breaker, defense_incense, water_cooler vao map; noi diegetic_desk.gd voi EventBus; tao hud.tscn toi gian (LED gio, Tỉnh Táo, Complain, icon tra/thuoc, vong tron hold, prompt).",
      criteria=[
          C("Smoke test LIVE Vulkan 90 frames, 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "smoke"], name="smoke_p2", expect="SMOKE_PASS")),
      ]),

    T("T-P2-06", "P2 Integration + Visual Sheet (sheet_P2.png) & Clip (clip_P2.mp4)", "P2", 4, "S",
      deps=["T-P2-05"],
      new=["tests/test_p2_integration.gd"],
      owns=["DOGFOOD_LOG.md", "tools/capture_views.gd", "tools/record_clip.gd"],
      work="Chay tu dong tren apartment_shift.tscn: van Radar -> dinh Toa Do Am -> uong tra -> hut thuoc -> ra hanh lang gat DP1 & thap DP2; bake sheet_P2.png + clip_P2.mp4 + filmstrip_P2.png va soi bang read_file.",
      criteria=[
          C("Test tich hop P2 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_integration.gd"], name="test_p2_integ", expect="PASS:")),
      ]),

    gate_task("P2", 5, "Bill test tay cam giac van Radar CRT, dinh Toa Do Am, uong tra/hut thuoc va chay ra hanh lang gat cau dao"),
]
