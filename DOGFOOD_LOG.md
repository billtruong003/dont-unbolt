# Bill The Dev Engine Dogfood Log

Ghi lại mọi lỗi, bất tiện hoặc điểm mạnh khi vận hành **Tọa Độ Âm v2.0** trên **Bill The Dev Engine (Godot 4.8 fork)**.

## Danh sách ghi nhận

### Phase P1 (Foundation, Assets, 4-Layer PSX Shaders & Seamless Map)
1. **`--headless --quit-after 3` khi chưa có `run/main_scene`:** Engine in `Error: Can't run project: no main scene defined in the project.` nhưng không thoát ngay trên Windows mà treo tới timeout. Workaround: dùng `--headless --editor --quit` cho bước parse/import.
2. **Autoloads khi chạy `--script`:** Khi chạy test qua `--script res://tests/test_xxx.gd`, script được compile trước khi `SceneTree` đăng ký global autoloads. Cần dùng `get_node_or_null("/root/...")` và `await process_frame` đầu `_initialize()`.
3. **`material_override` + `surface_override_material` trên primitive `MeshInstance3D`:** Khi gán đồng thời `material_override` (`StandardMaterial3D`) và `surface_override_material(0)` (`ShaderMaterial`) trên `BoxMesh` không có base material, `RendererRD::MaterialStorage::material_casts_shadows` báo `ERROR: Parameter "material" is null.` trong Forward+.
4. **Điểm mạnh:** Import 66 file `.glb` + compile toàn bộ 5 `.gdshader` PSX (vertex snap, affine UV, ordered Bayer 4x4, drowsy eyelids, blood threshold) trên Forward+ Vulkan RTX 3060 chạy rất nhanh (~11–28s) và ổn định 0 leak.

### Phase P2 (GameState, Radar + Tọa Độ Âm, 2 DP & Trà/Thuốc)
5. **`global_script_class_cache.cfg` khi chạy `--script`:** Khi thêm script mới có `class_name` (như `RadarController`, `DefenseManager`), cần chạy `--editor --quit` 1 lần để Godot cập nhật cache trước khi `--headless --script` có thể resolve tên class mới.

### Phase P3 (Social Deduction, Peephole & Gương Cầu Lồi `MirrorOnly`)
6. **Render Layer `cull_mask` cho `SubViewport`:** `Camera3D.cull_mask = 3` (Layer 1 + Layer 2 `MirrorOnly`) trên `ConvexMirror/MirrorViewport` kết hợp `Camera3D.cull_mask = 1` trên Player Camera hoạt động chính xác 100% ở Forward+ Vulkan — *The Drowned* tàng hình hoàn toàn với mắt thường nhưng hiện rõ nét trong Gương Cầu Lồi.
