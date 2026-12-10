# Tọa Độ Âm — V4 PSX Production Package (Godot 4.8)

Thư mục này chứa toàn bộ tài sản 3D V4 mới tinh, tối ưu hóa cho **Bill The Dev Engine (Godot 4.8)** mà **không ghi đè** bất kỳ file cũ nào trong project.

## Cấu trúc thư mục
- `textures/` — **4 tấm Pixel Atlas 1024×1024** (`< 2048px`, đã bake Scene AO + Edgewear + 15-bit Bayer dithering), dùng chung cho toàn bộ map & props (không bị trùng lặp texture!).
- `maps/ToaDoAm_Master_GroundFloor.gltf` — **Map Tầng Trệt đã xếp sẵn 100% đồ** (Phòng Bảo Vệ + Hành Lang + Sảnh Thang Máy + Bàn Thờ DP2 + Cầu Dao DP1 + Nhà Xe) + gắn sẵn hậu tố **`-col`** cho tường/sàn/trần/bàn để Godot tự sinh `StaticBody3D` Collision + đèn horror + Empty điểm spawn (`Spawn_*`).
- `maps/ToaDoAm_Master_CCTV.gltf` — **3 Phòng CCTV Diorama khép kín** (CH-1 Cổng Xe, CH-3 Sân Phơi, CH-4 Cầu Thang/Miếu) đã xếp sẵn đồ + `-col` Collision.
- `props/` — `34` props tách lẻ theo cụm (`saferoom/`, `hallway_dp/`, `cctv/`) dùng chung `../../textures/` để m spawn rời khi cần.
- `npcs_rigged/` — **7 NPC Cư Dân có xương (`Skeleton3D` 41 joints) + 6 NLA Animations** (`01_Idle_Creepy`, `02_Walk`, `03_Knock_Slow`, `04_Knock_Fast_Fake`, `05_Hold_Item_Idle`, `06_HeadTwitch_Jumpscare`) + socket xương `RightHandProp` / `LeftHandProp`.
- `monsters_rigged/` — **4 Quái Vật Độc Quyền có xương + 14 Horror Animations** (`The Drowned`, `Crawler CH-3`, `Shrine Keeper`, `Twisted Mimic`).
- `layout_transforms.json` — Tọa độ hệ Y-up Godot của toàn bộ props, đèn & điểm spawn.

## Lưu ý nhanh khi đưa vào Scene Godot 4.8
1. **Collision tự động:** Mở `maps/ToaDoAm_Master_GroundFloor.gltf` hoặc kéo vào Scene — mọi tường, sàn, trần, bàn bảo vệ, bàn thờ, xe máy đều đã tự tạo `StaticBody3D` nhờ hậu tố `-col`. Các bộ phận chuyển động (`DoorLeafPivot`, `DoorBolt`, `FanBlades`, `LeverPivot`, `PhoneHandset`) không có `-col` để gắn script quay/mở tự do.
2. **Hiệu ứng lửa/hương trên Bàn Thờ DP2:** Dùng 5 Empty socket có sẵn (`CandleFX_L`, `CandleFX_R`, `IncenseFX_1..3`) để gắn `GPUParticles3D` + `OmniLight3D` chập chờn.
3. **Cầm/thả đồ cho NPC:** Thêm `BoneAttachment3D` làm con của `Skeleton3D`, chọn `bone_name = "RightHandProp"`.
4. **Quái Bám Trần CH-3 (`MON_02_CrawlerAnomaly_Rigged.glb`):** Đặt tại `Spawn_CH3_CrawlerCeiling` với `rotation_degrees.z = 180` và chạy `01_Ceiling_Cling_Idle` / `02_Ceiling_Scuttle`.
