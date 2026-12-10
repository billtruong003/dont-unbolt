"""Phase P1: Foundation, Assets, 4-Layer PSX Shaders & Seamless Map."""
from dsl import T, C, cmd, doc, gate_task

PHASE = {
    "key": "P1",
    "order": 1,
    "name": "Foundation, Assets, 4-Layer PSX Shaders & Seamless Map",
    "goal": "Khoi tao project Godot 4.8, import PSX_Assets, 4 lop PSX shader + F1 debug, player controller va map lien mach apartment_shift.tscn",
    "gate": "Bill mo choi thu di bo trong chung cu, bam F1 soi 4 lop shader PSX va duyet P1",
    "armed": True,
}

TASKS = [
    T("T-P1-01", "Project Bootstrap & Harness + Multimodal QA Verifiers", "P1", 1, "S",
      new=[
          "project.godot",
          "tools/btd_check.ps1",
          "tools/run_gd_tests.gd",
          "tools/extract_unitypackage.py",
          "tools/bake_contact_sheet.py",
          "tools/verify_audio.py",
          "autoload/EventBus.gd",
          "data/shift_config.gd",
          "DOGFOOD_LOG.md",
      ],
      work="Khoi tao project.godot (Godot 4.8 Forward+, 4 Physics Layers, 6 Global Shader Params, InputMap), EventBus.gd, ShiftConfig, btd_check.ps1, run_gd_tests.gd, extract_unitypackage.py, bake_contact_sheet.py, verify_audio.py, DOGFOOD_LOG.md.",
      criteria=[
          C("Godot parse project sach 0 error",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "parse"], name="btd_parse")),
          C("DOGFOOD_LOG.md co tieu de chuan",
            doc("DOGFOOD_LOG.md", "# Bill The Dev Engine Dogfood Log")),
      ]),

    T("T-P1-02", "Asset Import tu PSX_Assets + Optional Drive Icons/VFX", "P1", 2, "M",
      deps=["T-P1-01"],
      new=["assets/models/**", "assets/textures/**", "tools/sync_assets.ps1"],
      work="Viet va chay tools/sync_assets.ps1 copy cac .glb da xac minh tu D:/Project/PSX_Assets vao assets/models/, pull/extract Drive icons & VFX neu co, chay --editor --import --headless kiem 0 loi import.",
      criteria=[
          C("Du >= 35 file .glb muc tieu va 0 loi import",
            cmd(["powershell", "-NoProfile", "-File", "tools/sync_assets.ps1", "-VerifyOnly"], name="verify_assets", expect="ASSETS_OK")),
      ]),

    T("T-P1-03", "4-Layer PSX Shaders & ShaderDirector + Bang Debug F1", "P1", 2, "M",
      deps=["T-P1-01"],
      new=[
          "shaders/psx_surface.gdshader",
          "shaders/psx_post.gdshader",
          "shaders/drowsy_eyelids.gdshader",
          "shaders/blood_threshold.gdshader",
          "shaders/flashlight_beam.gdshader",
          "autoload/ShaderDirector.gd",
          "scripts/psx_material_applier.gd",
          "scenes/ui/shader_debug_panel.tscn",
          "scripts/shader_debug_panel.gd",
          "tests/test_p1_shaders.gd",
      ],
      work="Cai dat du 5 shader PSX, ShaderDirector (Global Params + F1 Debug Panel), psx_material_applier.gd, shader_debug_panel.tscn.",
      criteria=[
          C("Test compile shader, toggle global params & material replacement PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p1_shaders.gd"], name="test_p1_shaders", expect="PASS:")),
      ]),

    T("T-P1-04", "Interactable Base, CameraRig & PlayerController", "P1", 3, "M",
      deps=["T-P1-02", "T-P1-03"],
      new=[
          "scripts/interactable.gd",
          "scripts/camera_rig.gd",
          "scripts/player_controller.gd",
          "tests/test_p1_player.gd",
      ],
      work="Interactable (click & hold), CameraRig (SeatAnchor/WalkHead/PeepholeAnchor + headbob + trauma shake), PlayerController (SEATED/WALKING/PEEPHOLE/JUMPSCARE, Stamina, Flashlight F, Raycast 2.4m).",
      criteria=[
          C("Test chuyen state, clamp goc quay ghe, stamina & den pin PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p1_player.gd"], name="test_p1_player", expect="PASS:")),
      ]),

    T("T-P1-05", "Prefabs Phong Bao Ve (security_desk, iron_door, diegetic_desk)", "P1", 3, "M",
      deps=["T-P1-02"],
      new=[
          "scripts/diegetic_desk.gd",
          "scripts/door_controller.gd",
          "scenes/prefabs/security_desk.tscn",
          "scenes/prefabs/iron_door.tscn",
      ],
      work="Lap rap security_desk.tscn voi cac prop .glb va diegetic_desk.gd (quat quay, LED, kim Radar, 3 dieu thuoc, vet mau); dung iron_door.tscn voi 2 vung interact Peephole & DoorHandle.",
      criteria=[
          C("Parse va instantiate ca 2 prefab 0 error",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "parse"], name="parse_p1_prefabs")),
      ]),

    T("T-P1-06", "Lap Rap Map Lien Mach apartment_shift.tscn + hallway_lighting.gd", "P1", 4, "L",
      deps=["T-P1-03", "T-P1-04", "T-P1-05"],
      new=["scripts/hallway_lighting.gd", "scenes/apartment_shift.tscn"],
      work="Xay 1 Scene lien mach 15x15m (Phong BV -> Cua Sat -> Hanh Lang 6m -> Sanh Cho + DP1 + DP2 + 3 hoc diorama y=-20) boc trong SubViewportContainer (psx_post) va chay psx_material_applier.",
      criteria=[
          C("Smoke test LIVE Vulkan 90 frames, 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "smoke"], name="smoke_p1", expect="SMOKE_PASS")),
      ]),

    T("T-P1-07", "P1 Integration, Visual Contact Sheet (sheet_P1.png), Clip & Dogfood #1", "P1", 5, "S",
      deps=["T-P1-06"],
      new=["tests/test_p1_integration.gd", "tools/capture_views.gd", "tools/record_clip.gd"],
      owns=["DOGFOOD_LOG.md"],
      work="Chay tich hop apartment_shift.tscn, chup 6 goc nhin -> bake qa_artifacts/sheet_P1.png + clip_P1.mp4 + filmstrip_P1.png, soi bang read_file, ghi muc dau DOGFOOD_LOG.md.",
      criteria=[
          C("Test tich hop P1 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p1_integration.gd"], name="test_p1_integ", expect="PASS:")),
      ]),

    gate_task("P1", 6, "Bill mo choi thu di bo trong chung cu, bam F1 soi 4 lop shader PSX va duyet P1"),
]
