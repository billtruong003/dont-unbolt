"""Phase P3: Social Deduction (4 NPC + 8 Rules) & Guong Cau Loi (The Drowned)."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P3",
    "order": 3,
    "name": "Social Deduction (4 NPC + 8 Rules) & Guong Cau Loi (The Drowned)",
    "goal": "Cai dat 4 NPC + 8 Quy Tac Dem + 3 kieu Mimic, Peephole Fisheye + Note Overlay, Guong Cau Loi MirrorOnly Layer 2 + The Drowned, va JumpscareDirector 5 thuc the",
    "gate": "Bill choi thu soi Lo Nhin Trom check 4 NPC, nhin Guong Cau Loi thay ma sau lung va chieu den pin duoi The Drowned",
    "armed": True,
}

TASKS = [
    T("T-P3-01", "Data 4 NPC, 8 Quy Tac Dem & Engine Suy Luan (social_deduction.gd)", "P3", 1, "M",
      deps=["T-P2-06"],
      new=[
          "data/npc_profile.gd",
          "data/night_rule.gd",
          "data/npc_catalog.gd",
          "scripts/social_deduction.gd",
          "tests/test_p3_deduction.gd",
      ],
      work="4 NPC (Di Nam, Hoang Gymer, Chi Lan, Anh Hau Shipper) + 8 Quy Tac Dem + generator dam bao bat bien toan hoc (is_real khong vi pham rule; is_real=false luon co it nhat 1 bang chung ro rang), thuong Buff / +34 Complain / Mimic.",
      criteria=[
          C("200-seed property test: 0 case vo nghiem, 4 buff dung, 3 kieu Mimic deu PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_deduction.gd"], name="test_p3_deduction", expect="PASS:")),
      ]),

    T("T-P3-02", "Peephole Fisheye, Prefab npc_actor & Bang Giay Note Quy Tac", "P3", 1, "M",
      deps=["T-P2-06"],
      new=[
          "shaders/peephole_fisheye.gdshader",
          "scenes/prefabs/npc_actor.tscn",
          "scripts/npc_actor.gd",
          "scenes/ui/note_overlay.tscn",
          "scripts/note_overlay.gd",
      ],
      work="npc_actor.tscn nap dong 4 model .glb + bien the crawler.glb; gan peephole_fisheye.gdshader khi o state PEEPHOLE; note_overlay.tscn hien thi 2-3 Quy Tac Dem + dong muc do khi bi The Sleeper.",
      criteria=[
          C("Parse va load 4 NPC .glb 0 error",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "parse"], name="parse_p3_npc")),
      ]),

    T("T-P3-03", "Guong Cau Loi (MirrorOnly Layer 2) & The Drowned Stalker", "P3", 1, "M",
      deps=["T-P2-06"],
      new=[
          "shaders/convex_mirror.gdshader",
          "scenes/prefabs/convex_mirror.tscn",
          "scenes/prefabs/drowned_entity.tscn",
          "scripts/drowned_stalker.gd",
          "tests/test_p3_drowned.gd",
      ],
      work="convex_mirror.tscn voi SubViewport 256x256 (cull_mask 0x3, bat/tat theo hallway_entered); drowned_entity.tscn o Layer 2 (0x2); lang nghe tube_light_blinked tien 4->3->2->1->0 (-35 Tinh Tao); chieu den pin >=1.0s stun 15s.",
      criteria=[
          C("Test bitmask Layer 2, tien buoc theo den chop, stun 1s & don quet step 0 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_drowned.gd"], name="test_p3_drowned", expect="PASS:")),
      ]),

    T("T-P3-04", "JumpscareDirector (5 Thuc The) & Tich Hop Toan Bo vao apartment_shift.tscn", "P3", 2, "M",
      deps=["T-P3-01", "T-P3-02", "T-P3-03"],
      new=["scripts/jumpscare_director.gd"],
      owns=[
          "scenes/apartment_shift.tscn",
          "scripts/door_controller.gd",
          "scripts/diorama_stage.gd",
          "scripts/player_controller.gd",
      ],
      work="JumpscareDirector cho 5 thuc the (mimic, sleeper, shrine_keeper, drowned, glitch), phan nhanh Fatal vs Non-fatal; noi social_deduction vao door_controller & diorama_stage; dat convex_mirror & drowned_entity tai Sanh Cho.",
      criteria=[
          C("Smoke test LIVE Vulkan 90 frames, 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "smoke"], name="smoke_p3", expect="SMOKE_PASS")),
      ]),

    T("T-P3-05", "P3 Integration + Mirror/Peephole Contact Sheet (sheet_P3.png) & Clip (clip_P3.mp4)", "P3", 3, "S",
      deps=["T-P3-04"],
      new=["tests/test_p3_integration.gd"],
      owns=["DOGFOOD_LOG.md", "tools/capture_views.gd", "tools/record_clip.gd"],
      work="Test song: Nguoi That -> nhan Buff; Mimic -> tu choi an toan; Sanh Cho -> chup A/B Player Camera KHONG thay The Drowned vs Guong Cau Loi THAY RO The Drowned; trigger Sleeper. Bake sheet_P3.png + clip_P3.mp4 + filmstrip_P3.png va soi bang read_file.",
      criteria=[
          C("Test tich hop P3 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_integration.gd"], name="test_p3_integ", expect="PASS:")),
      ]),

    gate_task("P3", 4, "Bill choi thu soi Lo Nhin Trom check 4 NPC, nhin Guong Cau Loi thay ma sau lung va chieu den pin duoi The Drowned"),
]
