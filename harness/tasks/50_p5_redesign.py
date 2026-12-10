"""Phase P5: Redesign & Polish - Quality Gate, Unified 640x360 PSX Shaders, Map Architecture, Tactile CRT & 4 NPCs."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P5",
    "order": 5,
    "name": "Redesign & Polish: Quality Gate, Unified PSX Shaders, Map Logic, Tactile CRT & NPCs",
    "goal": "Khac phuc triet de loi chong lan map, shader lech texel density, CRT mo & thieu num van, 4 kenh CCTV black void, va 4 NPC quay lung/vo hinh; chuan hoa Visual/Geometry Quality Gate trong Bill Harness v2.",
    "gate": "Full regression P1..P5 + Visual/Geometry Quality Gate 100% PASS + Bill choi thu va duyet ban Redesign!",
    "armed": True,
}

TASKS = [
    T("T-P5-01", "Harness Visual, Geometry & Texel Quality Gate (qa_quality_gate.gd)", "P5", 1, "M",
      deps=["T-P4-04"],
      new=["tools/qa_quality_gate.gd"],
      owns=["tools/audit_capture_all.gd"],
      work="Xay dung cong kiem dinh tu dong kiem tra: 0 overlap AABB giua prop/kien truc, 0 prop san lo lung/chim, 4 kenh CCTV khong black void, 4 NPC nhin thang vao mat than & hien ro, va texel/shader dong nhat (hien ho tro flag chon nhom check).",
      criteria=[
          C("Script qa_quality_gate.gd chay live Vulkan va bao cao du 5 nhom chi so",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_gate_smoke", expect="QA_GATE_REPORT_DONE")),
      ]),

    T("T-P5-02", "Unified 640x360 PSX Render Pipeline & Cohesive Texel Density Shaders", "P5", 2, "M",
      deps=["T-P5-01"],
      owns=[
          "shaders/psx_surface.gdshader",
          "shaders/psx_post.gdshader",
          "scripts/psx_material_applier.gd",
          "autoload/ShaderDirector.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Thong nhat do phan giai 3D 640x360 (stretch_shrink=2), nang cap psx_surface voi world/texel tiling chuan hoa + quantized PSX lighting + distance fog muot + loai bo untextured flat 2x2; nang cap psx_post voi Bayer dither khop luoi 640x360, halation/bloom nhe va color grade kinh di A Dong.",
      criteria=[
          C("Kiem dinh shader & texel density PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p1_shaders.gd"], name="test_p5_shaders", expect="PASS:")),
          C("Smoke test live Vulkan 640x360 PASS 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "smoke"], name="smoke_p5_shader", expect="SMOKE_PASS")),
      ]),

    T("T-P5-03", "Redesign SafeRoom Architecture, Tiled Floor, Door Jamb & Guard Booth Props", "P5", 3, "M",
      deps=["T-P5-02"],
      owns=["scenes/apartment_shift.tscn", "scenes/prefabs/security_desk.tscn", "scenes/prefabs/iron_door.tscn", "scripts/diegetic_desk.gd"],
      work="Sua san terrazzo tiling dung mat do texel, dong khung cua sat an khop texture tuong, trang tri bang tin/lich/dong ho/so quy tac chuan phong bao ve chung cu VN, go Label3D vector tho kech.",
      criteria=[
          C("Kiem dinh SafeRoom 0 overlap & 0 float PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_saferoom", expect="SAFEROOM_OK")),
      ]),

    T("T-P5-04", "Redesign LobbyLeft & Hallway T-Junction (0 Overlap, Proper Mirror & WaterCooler)", "P5", 4, "M",
      deps=["T-P5-03"],
      owns=["scenes/apartment_shift.tscn", "scenes/prefabs/water_cooler.tscn", "scenes/prefabs/convex_mirror.tscn"],
      work="Bo tri lai LobbyLeft khong chong lan giua Elevator/Mailboxes/Couch, ke WaterCooler sat tuong khong chan loi, treo ConvexMirror dung do cao & goc nhin hanh lang, gan bien chi dan nga ba khong chim tuong.",
      criteria=[
          C("Kiem dinh Lobby & Hallway 0 overlap & 0 float PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_lobby", expect="LOBBY_OK")),
      ]),

    T("T-P5-05", "Redesign GarageDP1 (Grounded Breaker, Eye-Level HV Sign & Garage Dressing)", "P5", 5, "M",
      deps=["T-P5-04"],
      owns=["scenes/apartment_shift.tscn", "scenes/prefabs/defense_breaker.tscn"],
      work="Ha DefenseBreaker cham san 0.0m, ha SignHV xuong tam mat 1.85m, bo tri xe may/thung hang/vet o tuong dung khong khi nha xe chung cu, mo rong vung tuong tac DP1 de bam [E] muot.",
      criteria=[
          C("Kiem dinh GarageDP1 0 overlap & 0 float PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_garage", expect="GARAGE_OK")),
      ]),

    T("T-P5-06", "Redesign StairwellDP2 (Open Shrine Alcove, 0 Stair Overlap, Reachable Incense)", "P5", 6, "M",
      deps=["T-P5-05"],
      owns=["scenes/apartment_shift.tscn", "scenes/prefabs/defense_incense.tscn", "scripts/player_controller.gd"],
      work="Tach han ban tho Bat Huong DP2 ra khoi gam cau thang cheo sang khoang hanh lang/chieu nghi rong thoang co san lien mach 0 lo den, 0 chong lan voi StairModule; treo OfudaWall dung do cao tuong; dam bao dung truoc ban tho giu [E] 2.5s luon an 100%.",
      criteria=[
          C("Kiem dinh TOAN BO MAP 0 overlap & 0 float PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_map_all", expect="MAP_GEOMETRY_PASS")),
      ]),

    T("T-P5-07", "Tactile CRT Rig: Rotating 3D Tuning Knob, Channel Buttons, Dial Bar & CRT Zoom", "P5", 7, "M",
      deps=["T-P5-06"],
      owns=[
          "scenes/prefabs/crt_rig.tscn",
          "shaders/crt_monitor.gdshader",
          "scripts/diorama_stage.gd",
          "scripts/camera_rig.gd",
          "scripts/player_controller.gd",
          "scripts/hud_controller.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Them num van 3D (TuningKnob) xoay theo cuon chuot, 4 nut kenh sang den LED, thanh tan so analog voi kim do + den LOCK/AM; them che do Zoom sat man hinh CRT ([TAB] hoac Click CRT -> CRT_FOCUS) de doc ro chi tiet; nang cap shader crt_monitor sac net khong mo vat the.",
      criteria=[
          C("Test Radar & CRT Focus PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_radar.gd"], name="test_p5_radar", expect="PASS:")),
          C("Smoke test CRT Focus & Knob PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "smoke"], name="smoke_p5_crt", expect="SMOKE_PASS")),
      ]),

    T("T-P5-08", "Rebuild 4 CCTV Dioramas (100% Enclosed Rooms, Clear Lighting & Readable Evidence)", "P5", 8, "M",
      deps=["T-P5-07"],
      owns=["scenes/apartment_shift.tscn", "scripts/diorama_stage.gd"],
      work="Xay kin 100% tuong/san/tran cho CH-1 (Cong Nha Xe + xe may + hop com tam trang + bong ma), CH-2 (Hanh Lang chuan goc cao), CH-3 (Khu Phoi Do tuong kin + binh nuoc xanh noi bat + crawler tran nha), CH-4 (Mieu Tho tuong gach + Ofuda + 3 nhang do chay/tat + bong Di Nam).",
      criteria=[
          C("Kiem dinh 4 kenh CCTV 0 black-void & evidence ro rang PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_cctv", expect="CCTV_QUALITY_PASS")),
      ]),

    T("T-P5-09", "Redesign 4 NPCs: Correct Facing, Normalized Scale, Vietnamese Outfits & Peephole Lighting", "P5", 9, "M",
      deps=["T-P5-08"],
      owns=["scripts/npc_actor.gd", "scenes/prefabs/iron_door.tscn", "scenes/apartment_shift.tscn", "data/npc_catalog.gd"],
      work="Xoay dung mat 4/4 NPC huong thang vao mat than, chuan hoa chieu cao/pivot Di Nam (1.62m dung tren san) va 3 NPC con lai, phan biet ro trang phuc (go chu POLICE khoi Anh Hau shipper, ao do ro cho Chi Lan), bo sung den chieu mat diu tu tran hanh lang & animation tho/rung nhe.",
      criteria=[
          C("Kiem dinh 4/4 NPC nhin dung mat & ro net qua mat than PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_npcs", expect="NPC_QUALITY_PASS")),
          C("Test Social Deduction P3 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_deduction.gd"], name="test_p5_social", expect="PASS:")),
      ]),

    T("T-P5-10", "Final Visual Audit, Full Quality Gate, Updated Showcase & P1..P5 Regression", "P5", 10, "M",
      deps=["T-P5-09"],
      owns=["tools/capture_views.gd", "tools/record_clip.gd", "tools/audit_capture_all.gd", "DOGFOOD_LOG.md"],
      work="Chay toan bo qa_quality_gate.gd (ALL_QUALITY_GATES_PASS), E2E Live Autoplay, chup lai audit_rooms.png, audit_crt_and_npcs.png, sheet_FINAL.png, quay lai showcase_ToaDoAm.mp4 & filmstrip_FINAL.png, soi mat xac nhan 100% sach dep.",
      criteria=[
          C("FULL Visual/Geometry/CCTV/NPC Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live"], name="qa_p5_all", expect="ALL_QUALITY_GATES_PASS")),
          C("Full E2E Live Autoplay PASS 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_e2e_autoplay.gd", "-Live"], name="test_p5_e2e", expect="E2E_ALL_PASS")),
      ]),

    gate_task("P5", 11, "Full regression P1..P5 + Visual/Geometry Quality Gate 100% PASS + Bill choi thu va duyet ban Redesign!"),
]
