# Bill The Dev Engine Dogfood Log

Ghi lại mọi lỗi, bất tiện hoặc điểm mạnh khi vận hành **Tọa Độ Âm v2.0 / v3.0 (V4 Package)** trên **Bill The Dev Engine (Godot 4.8 fork)**.

## Danh sách ghi nhận chi tiết

### Phase P1–P4
1. **`--headless --quit-after 3` khi chưa có `run/main_scene`:** Engine in `Error: Can't run project: no main scene defined in the project.` nhưng không thoát ngay trên Windows mà treo tới timeout. Workaround: dùng `--headless --editor --quit` cho bước parse/import.
2. **Autoloads khi chạy `--script`:** Khi chạy test qua `--script res://tests/test_xxx.gd`, script được compile trước khi `SceneTree` đăng ký global autoloads. Cần dùng `get_node_or_null("/root/...")` và `await process_frame` đầu `_initialize()`.
3. **`material_override` + `surface_override_material` trên `MeshInstance3D`:** Khi gán đồng thời `material_override` (`StandardMaterial3D`) và `surface_override_material(0)` (`ShaderMaterial`), `RendererRD::MaterialStorage::material_casts_shadows` (Forward+) và `RendererDummy::MaterialStorage::material_get_instance_shader_parameters` (Headless) báo `ERROR: Parameter "material" is null.`.
4. **`global_script_class_cache.cfg` khi chạy `--script`:** Khi thêm script mới có `class_name`, cần chạy `--editor --quit` 1 lần để Godot cập nhật cache trước khi `--headless --script` resolve được tên class mới.
5. **Render Layer `cull_mask` & 4-Layer PSX Shaders:** `Camera3D.cull_mask = 3` (Layer 1 + Layer 2 `MirrorOnly`) trên `ConvexMirror/MirrorViewport` chạy ổn định trên Forward+ Vulkan RTX 3060 với 0 memory leak.

### Phase P5 (Redesign & Quality Gate)
6. **Shader array trailing comma (`psx_post.gdshader`):** Godot 4.8 GLSL parser từ chối dấu phẩy cuối trong `const float BAYER[16] = { ..., };` khi scene chứa shader load live (cần live-scene gate để phát hiện ngay).
7. **`Basis.slerp` với Transform3D làm tròn từ `.tscn`:** Khi một `Node3D` cha có rotation lưu trong `.tscn` bị làm tròn (`0.98, 0.17`), `global_basis.slerp(...)` báo lỗi chưa normalize -> luôn gọi `.orthonormalized()` trước khi `slerp`.
8. **`SubViewport` `640×360` (`stretch_shrink = 2`, `Nearest`) + `480×360` CCTV:** Chạy ổn định 60fps trên Vulkan Forward+ và giúp thống nhất mật độ texel toàn scene.

### Phase P6 (V4 3D Production Package, 11 Rigged Characters/Monsters & Chilla's Art v3.0 Overhaul)
9. **glTF 2.0 `KHR_lights_punctual` Blender Wattage Scale:** Khi nhập `ToaDoAm_Master_GroundFloor.gltf` / `ToaDoAm_Master_CCTV.gltf`, các đèn `HLight_*` xuất từ Blender với công suất `48W..340W` map thẳng sang `light_energy` cao gây cháy trắng trên Forward+ tonemapper -> tách/xóa `HLight_*` khi khởi tạo để dùng hệ thống `OmniLight3D` / `SpotLight3D` điều khiển động theo trạng thái `DP1`/`DP2` và Jumpscare.
10. **Skinned Mesh + NLA `AnimationPlayer` + Custom PSX Shader (`alpha_scissor`):** Toàn bộ **7 V4 Rigged NPCs (42 animations)** và **4 V4 Rigged Monsters (14 horror animations)** chạy cực mượt với `PsxMaterialApplier` (chuyển `alphaMode: BLEND` tóc sang `alpha_scissor_threshold = 0.35`, giữ nguyên `Skeleton3D` skinning & 3 Render Layers: `Layer 1` World, `Layer 2` `MirrorOnly` cho *The Drowned*, `Layer 3` `DirectEyeOnly` cho *Ma Không Bóng CH-2*).
11. **`AudioServer` Dynamic Bus Effect (`AudioEffectLowPassFilter` + `AudioEffectReverb`):** Đổi trực tiếp `cutoff_hz` (`720 Hz ↔ 20000 Hz`) trên bus `World3D_Hallway` theo sự kiện qua cửa sắt hoạt động tức thì cả ở Live Vulkan lẫn `--headless` với 0 spike CPU và 0 pop âm thanh.

### Phase P8 (Technical Artist WYSIWYG Workflow & Hand-Off Spec cho Godot Remaster Session)
12. **3D Editor Viewport Preview khi `WorldEnvironment` nằm bên trong `SubViewport` (Đề xuất C++ cho Godot Remaster Session):**
    - **Triệu chứng:** Các game PSX / Pixel-3D bọc cảnh 3D trong `SubViewportContainer -> SubViewport` để hạ phân giải. Nếu đặt `WorldEnvironment` bên trong `SubViewport` (mà chưa đặt `default_environment`), 3D Editor Viewport ở ngoài Root không tìm thấy `WorldEnvironment` nên tự bật **Preview Sunlight + Preview Sky ban ngày**, chiếu xuyên qua tường `cull_back` làm trắng lóa toàn bộ scene đối với Level/3D Artist.
    - **Đề xuất cho Godot Remaster Session:** Trong `Node3DEditorViewport`: nếu root scene không có `WorldEnvironment` nhưng có `SubViewport -> WorldEnvironment` con trực tiếp, tự động fallback dùng `Environment` đó cho 3D Editor Preview (hoặc thêm nút 1-click *"Inherit SubViewport Environment"* cạnh icon Preview Sun/Sky trên thanh toolbar 3D), kèm tùy chọn `clamp_punctual_light_energy` trong glTF Importer để đèn Blender `KHR_lights_punctual` không cháy sáng gấp 50 lần trong Editor.
    - **Giải pháp Project-side đã áp dụng ngay trong *Tọa Độ Âm*:** Tách `res://environments/night_psx_env.tres` làm `rendering/environment/defaults/default_environment`, thêm `EditorWorldEnvironment` + `@tool EditorNightPreview` (ẩn `HLight_*` thừa & áp PSX/bảng màu trang phục NPC trực tiếp trong Editor) + `tools/gltf_clean_lights_import.gd`.

---

## Top 5 Đề Xuất Cho Milestone 1 Của Bill The Dev Engine

1. **Thoát ngay với exit code khác 0 khi thiếu `run/main_scene` ở `--headless --quit-after N`:** Hiện tại engine bị treo tới timeout thay vì return ngay sau khi in lỗi `no main scene defined`.
2. **Tự động cập nhật `global_script_class_cache.cfg` & đăng ký Autoloads trước khi compile `--script`:** Giúp CLI test runner (`--headless --script`) không cần chạy thêm 1 vòng `--editor --quit` khi vừa tạo file `class_name` mới.
3. **Guard an toàn khi `MeshInstance3D` có cả `material_override` và `surface_override_material`:** Tránh `ERROR: Parameter "material" is null.` trong `MaterialStorage::material_casts_shadows` và `RendererDummy`.
4. **Tùy chọn chuẩn hóa cường độ đèn `KHR_lights_punctual` trong glTF Importer:** Cho phép scale/clamp watt Blender sang dải `light_energy` hợp lý (`0.5..3.0`) hoặc cờ tắt import đèn nhúng ngay trong `.import` preset.
5. **Giữ vững tốc độ Forward+ Vulkan, `Skeleton3D` GLB Importer & Multi-`SubViewport` (`cull_mask`):** Ba `SubViewport` có lọc Render Layer độc lập (`PlayerCam mask=5`, `CrtCam mask=1`, `MirrorCam mask=3`) + 52 tài sản V4 + 28 clip WAV tổng hợp chạy 60fps ổn định với `0 ERROR` và `0 memory leak`.
