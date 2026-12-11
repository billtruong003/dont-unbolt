"""Phase P16: PSX Art Direction Polish, Uniform Texel Density, Hourly Color Script & Itch.io Launch Kit (VI & EN)."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P16",
    "order": 16,
    "name": "PSX Art Direction Polish & Itch.io Launch Kit (Pure VI & Pure EN)",
    "goal": "Nang tam hinh anh PSX cinematic chuan muc va chot ban phat hanh Itch.io: (1) Dong bo Texel Density ~32-64 px/m toan map; (2) Thu bac anh sang 2-3 diem sang dan mat + goc toi chu dich; (3) Bang mau chuyen theo gio (0h am -> 3h xanh tim -> 5h do sam) + suong mu hanh lang day dan; (4) Den pin chum hep tuong phan cao + khop do phan giai texture nhan vat; (5) QA Vulkan Final, Full Regression P1..P16, Release ZIP & Itch.io Launch Kit thuan VI / thuan EN.",
    "gate": "Full regression P1..P16 + PSX Art Direction + Final Release ZIP & Pure VI/EN Itch.io Launch Kit PASS — Bill duyet phat hanh!",
    "armed": True,
}

TASKS = [
    T("T-P16-01", "Uniform Texel Density (~32-64 px/m) Across Walls, Floors, Desk & Props", "P16", 1, "M",
      deps=["T-P15-08"],
      new=[
          "tests/test_p16_texel_density.gd",
      ],
      owns=[
          "scenes/apartment_shift.tscn",
          "scenes/prefabs/security_desk.tscn",
          "shaders/psx_surface.gdshader",
      ],
      work="Ra soat va dong bo UV scale toan bo tuong, san, ban, dao cu dat mat do ~32-64 px/m dong deu de xoa cam giac be mat mo/net lan lon.",
      criteria=[
          C("Uniform Texel Density Audit Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p16_texel_density.gd"], name="test_p16_01_td", expect="PASS:")),
      ]),

    T("T-P16-02", "Lighting Hierarchy (2-3 Focal Lights per Frame) & Intentional Deep Shadows", "P16", 2, "M",
      deps=["T-P16-01"],
      new=[
          "tests/test_p16_lighting_hierarchy.gd",
      ],
      owns=[
          "scenes/apartment_shift.tscn",
          "scripts/hallway_lighting.gd",
          "environments/night_psx_env.tres",
      ],
      work="Toi uu thu bac anh sang chi giu 2-3 nguon sang dan mat moi khung hinh (cua, TV, ban tho nhang) va giu vung bong toi sau co chu dich o gam ban, sau ke vat chung.",
      criteria=[
          C("Lighting Hierarchy & Shadow Contrast Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p16_lighting_hierarchy.gd"], name="test_p16_02_lh", expect="PASS:")),
      ]),

    T("T-P16-03", "Hourly Color Script (0h Warm Amber -> 3h Cold Blue-Violet -> 5h Crimson Pre-Dawn) & Corridor Fog", "P16", 3, "M",
      deps=["T-P16-02"],
      new=[
          "scripts/hourly_atmosphere.gd",
          "tests/test_p16_hourly_atmosphere.gd",
      ],
      owns=[
          "scenes/apartment_shift.tscn",
          "environments/night_psx_env.tres",
          "shaders/psx_post.gdshader",
      ],
      work="Tao script chuyen bang mau & do day suong mu hanh lang muot ma theo gio trong dem (0h vang am -> 3h xanh tim lanh -> 5h do sam truoc binh minh).",
      criteria=[
          C("Hourly Color Script & Fog Progression Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p16_hourly_atmosphere.gd"], name="test_p16_03_ha", expect="PASS:")),
      ]),

    T("T-P16-04", "Tight-Beam High-Contrast Flashlight (Fear Flicker) & Matched Character Texture Resolution", "P16", 4, "M",
      deps=["T-P16-03"],
      new=[
          "tests/test_p16_flashlight_npc_tex.gd",
      ],
      owns=[
          "scripts/player_controller.gd",
          "scripts/hand_viewmodel.gd",
          "scripts/npc_actor.gd",
      ],
      work="Tinh chinh den pin chum hep tuong phan cao (chop nhe theo muc Hoang so) va dong bo do phan giai texture nhan vat khop moi truong PSX.",
      criteria=[
          C("Flashlight Contrast & Character Texture Match Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p16_flashlight_npc_tex.gd"], name="test_p16_04_fn", expect="PASS:")),
      ]),

    T("T-P16-05", "Live Vulkan Final Verification, Full Audit P1..P16, Release ZIP & Pure VI/EN Itch.io Launch Kit", "P16", 5, "M",
      deps=["T-P16-04"],
      new=[
          "tools/capture_p16_final.gd",
          "tools/build_itch_kit.py",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup Live Vulkan sheet_P16.png & sheet_FINAL_v6.png, chay full regression P1..P16, dong goi ban Release ZIP cuoi cung va xuat bo Itch.io Launch Kit tach biet thuan VI / thuan EN (Cover 630x500, Banner 960x300, mo ta & CSS).",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p16_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P16", 6, "PSX Art Direction Polish, Full Regression P1..P16, Release ZIP & Pure VI/EN Itch.io Launch Kit 100% PASS — Bill duyet phat hanh!"),
]
