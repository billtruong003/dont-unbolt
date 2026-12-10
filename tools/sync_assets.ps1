param(
    [switch]$VerifyOnly
)

$ErrorActionPreference = "Stop"
$ProjectDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SrcRoot = "D:\Project\PSX_Assets"
$Lowbit = Join-Path $SrcRoot "LowbitLab_MegaBundle\packs"
$Other = Join-Path $SrcRoot "Other_Packs"

$SecOffice = Join-Path $Lowbit "PSX_Night_Watch_Security_Office_v1_1\Models\GLB"
$AptBlock = Join-Path $Lowbit "PSX_Apartment_Block_v1\Models\GLB"
$House90s = Join-Path $Lowbit "PSX_90s_House_v1_1\Demo\Godot\kits\kit"
$Liminal = Join-Path $Lowbit "PSX_Liminal_Office_Props_v1\PSX_Liminal_Office_Props\GLB"
$Konbini = Join-Path $Lowbit "PSX_Japanese_Street_Konbini_v1\Models\GLB"
$Pickups = Join-Path $Lowbit "PSX_Weapons_Pickups_v1\PSX_Weapons_Pickups\GLB"
$Vehicles = Join-Path $Lowbit "PSX_Retro_Cars_Vehicles_v1_1\PSX_Retro_Cars_Vehicles\GLB"
$Cult = Join-Path $Lowbit "PSX_Cabin_in_the_Woods_and_Cult_v1\Models\GLB"
$Monsters = Join-Path $Lowbit "PSX_Horror_NPCs_and_Monsters_v1\PSX_Horror_NPCs_and_Monsters\Models\GLB"
$JpHorror = Join-Path $Other "psx-japanese-horror-village-free\export\glb"

$Mappings = @(
    # Desk
    @{ Src = "$SecOffice\Security_office\guard_desk.glb"; Dst = "assets/models/desk/guard_desk.glb" },
    @{ Src = "$SecOffice\Security_office\console_desk.glb"; Dst = "assets/models/desk/console_desk.glb" },
    @{ Src = "$SecOffice\Security_office\office_chair.glb"; Dst = "assets/models/desk/office_chair.glb" },
    @{ Src = "$SecOffice\Security_office\crt_monitor.glb"; Dst = "assets/models/desk/crt_monitor.glb" },
    @{ Src = "$SecOffice\Security_office\crt_monitor_static.glb"; Dst = "assets/models/desk/crt_monitor_static.glb" },
    @{ Src = "$SecOffice\Security_office\vcr_rack.glb"; Dst = "assets/models/desk/vcr_rack.glb" },
    @{ Src = "$SecOffice\Security_office\alarm_panel.glb"; Dst = "assets/models/desk/alarm_panel.glb" },
    @{ Src = "$SecOffice\Security_office\desk_lamp.glb"; Dst = "assets/models/desk/desk_lamp.glb" },
    @{ Src = "$SecOffice\Security_office\logbook.glb"; Dst = "assets/models/desk/logbook.glb" },
    @{ Src = "$SecOffice\Security_office\calendar.glb"; Dst = "assets/models/desk/calendar.glb" },
    @{ Src = "$SecOffice\Security_office\corkboard.glb"; Dst = "assets/models/desk/corkboard.glb" },
    @{ Src = "$SecOffice\Security_office\wall_clock.glb"; Dst = "assets/models/desk/wall_clock.glb" },
    @{ Src = "$SecOffice\Security_office\poster_rules.glb"; Dst = "assets/models/desk/poster_rules.glb" },
    @{ Src = "$AptBlock\06_Clutter\rotary_phone.glb"; Dst = "assets/models/desk/rotary_phone.glb" },
    @{ Src = "$AptBlock\06_Clutter\desk_fan.glb"; Dst = "assets/models/desk/desk_fan.glb" },
    @{ Src = "$House90s\kettle.glb"; Dst = "assets/models/desk/kettle.glb" },
    @{ Src = "$Liminal\coffee_mug.glb"; Dst = "assets/models/desk/coffee_mug.glb" },
    @{ Src = "$Konbini\03_Konbini_Exterior\konbini_ashtray_stand.glb"; Dst = "assets/models/desk/ashtray.glb" },
    @{ Src = "$Pickups\note_paper.glb"; Dst = "assets/models/desk/note_paper.glb" },

    # Arch
    @{ Src = "$AptBlock\07_Entry_Balcony\front_door_peephole.glb"; Dst = "assets/models/arch/front_door_peephole.glb" },
    @{ Src = "$SecOffice\Walls\wall_beige_green_4m.glb"; Dst = "assets/models/arch/wall_beige_green_4m.glb" },
    @{ Src = "$SecOffice\Walls\wall_guard_window_4m.glb"; Dst = "assets/models/arch/wall_guard_window_4m.glb" },
    @{ Src = "$SecOffice\Floors_and_ground\floor_terrazzo_4m.glb"; Dst = "assets/models/arch/floor_terrazzo_4m.glb" },
    @{ Src = "$SecOffice\Ceilings\ceiling_tile_4m.glb"; Dst = "assets/models/arch/ceiling_tile_4m.glb" },
    @{ Src = "$AptBlock\01_Corridor\corridor_straight_4m.glb"; Dst = "assets/models/arch/corridor_straight_4m.glb" },
    @{ Src = "$AptBlock\01_Corridor\corridor_corner_4m.glb"; Dst = "assets/models/arch/corridor_corner_4m.glb" },
    @{ Src = "$AptBlock\01_Corridor\corridor_t_junction_4m.glb"; Dst = "assets/models/arch/corridor_t_junction_4m.glb" },
    @{ Src = "$AptBlock\01_Corridor\corridor_wall_damaged_4m.glb"; Dst = "assets/models/arch/corridor_wall_damaged_4m.glb" },
    @{ Src = "$AptBlock\01_Corridor\ceiling_broken_light_4m.glb"; Dst = "assets/models/arch/ceiling_broken_light_4m.glb" },
    @{ Src = "$SecOffice\Signs_and_lights\fluorescent_hanging.glb"; Dst = "assets/models/arch/fluorescent_hanging.glb" },
    @{ Src = "$AptBlock\02_Stairwell\stair_module_u_4m.glb"; Dst = "assets/models/arch/stair_module_u_4m.glb" },
    @{ Src = "$AptBlock\02_Stairwell\stairwell_wall_4m.glb"; Dst = "assets/models/arch/stairwell_wall_4m.glb" },

    # Props
    @{ Src = "$Pickups\flashlight.glb"; Dst = "assets/models/props/flashlight.glb" },
    @{ Src = "$Pickups\matchbox.glb"; Dst = "assets/models/props/matchbox.glb" },
    @{ Src = "$AptBlock\06_Clutter\wall_stain_mould.glb"; Dst = "assets/models/props/wall_stain_mould.glb" },
    @{ Src = "$AptBlock\06_Clutter\wall_stain_water.glb"; Dst = "assets/models/props/wall_stain_water.glb" },
    @{ Src = "$AptBlock\06_Clutter\wall_stain_soot.glb"; Dst = "assets/models/props/wall_stain_soot.glb" },
    @{ Src = "$AptBlock\06_Clutter\bottles_cluster.glb"; Dst = "assets/models/props/bottles_cluster.glb" },
    @{ Src = "$AptBlock\06_Clutter\cardboard_box_small.glb"; Dst = "assets/models/props/cardboard_box_small.glb" },
    @{ Src = "$SecOffice\Lobby\water_cooler.glb"; Dst = "assets/models/props/water_cooler.glb" },
    @{ Src = "$Liminal\couch.glb"; Dst = "assets/models/props/couch.glb" },
    @{ Src = "$AptBlock\03_Building\mailbox_wall_4m.glb"; Dst = "assets/models/props/mailbox_wall_4m.glb" },
    @{ Src = "$AptBlock\03_Building\elevator_wall_closed_4m.glb"; Dst = "assets/models/props/elevator_wall_closed_4m.glb" },
    @{ Src = "$AptBlock\03_Building\intercom_panel.glb"; Dst = "assets/models/props/intercom_panel.glb" },
    @{ Src = "$AptBlock\03_Building\lamp_bare_bulb.glb"; Dst = "assets/models/props/lamp_bare_bulb.glb" },
    @{ Src = "$AptBlock\03_Building\trash_chute_hatch.glb"; Dst = "assets/models/props/trash_chute_hatch.glb" },
    @{ Src = "$SecOffice\Server_and_electrical\breaker_panel.glb"; Dst = "assets/models/props/breaker_panel.glb" },
    @{ Src = "$SecOffice\Server_and_electrical\electrical_cabinet.glb"; Dst = "assets/models/props/electrical_cabinet.glb" },
    @{ Src = "$SecOffice\Signs_and_lights\sign_high_voltage.glb"; Dst = "assets/models/props/sign_high_voltage.glb" },
    @{ Src = "$AptBlock\07_Entry_Balcony\clothes_drying_rack.glb"; Dst = "assets/models/props/clothes_drying_rack.glb" },
    @{ Src = "$Vehicles\motorcycle.glb"; Dst = "assets/models/props/motorcycle.glb" },

    # Shrine
    @{ Src = "$Cult\03_Ritual\stone_altar.glb"; Dst = "assets/models/shrine/stone_altar.glb" },
    @{ Src = "$Cult\03_Ritual\candle_cluster_a.glb"; Dst = "assets/models/shrine/candle_cluster_a.glb" },
    @{ Src = "$Cult\03_Ritual\candle_single.glb"; Dst = "assets/models/shrine/candle_single.glb" },
    @{ Src = "$Cult\03_Ritual\hanging_charm.glb"; Dst = "assets/models/shrine/hanging_charm.glb" },
    @{ Src = "$JpHorror\SM_JV_Horror_OfudaWall_A.glb"; Dst = "assets/models/shrine/SM_JV_Horror_OfudaWall_A.glb" },

    # Characters
    @{ Src = "$JpHorror\SM_JV_Character_Farmer_Elder_A.glb"; Dst = "assets/models/characters/SM_JV_Character_Farmer_Elder_A.glb" },
    @{ Src = "$JpHorror\SM_JV_Character_Yokai_Onryo_A.glb"; Dst = "assets/models/characters/SM_JV_Character_Yokai_Onryo_A.glb" },
    @{ Src = "$Monsters\01_Survivors_Law\survivor_a.glb"; Dst = "assets/models/characters/survivor_a.glb" },
    @{ Src = "$Monsters\01_Survivors_Law\survivor_b.glb"; Dst = "assets/models/characters/survivor_b.glb" },
    @{ Src = "$Monsters\01_Survivors_Law\cop.glb"; Dst = "assets/models/characters/cop.glb" },
    @{ Src = "$Monsters\02_Undead_Beasts\crawler.glb"; Dst = "assets/models/characters/crawler.glb" },
    @{ Src = "$Monsters\02_Undead_Beasts\zombie.glb"; Dst = "assets/models/characters/zombie.glb" },
    @{ Src = "$Monsters\04_Occult_Uncanny\hooded_figure.glb"; Dst = "assets/models/characters/hooded_figure.glb" },
    @{ Src = "$Monsters\04_Occult_Uncanny\mannequin.glb"; Dst = "assets/models/characters/mannequin.glb" },
    @{ Src = "$Monsters\04_Occult_Uncanny\cultist.glb"; Dst = "assets/models/characters/cultist.glb" }
)

if (-not $VerifyOnly) {
    foreach ($m in $Mappings) {
        if (-not (Test-Path $m.Src)) {
            Write-Warning "Missing source: $($m.Src)"
            continue
        }
        $dstPath = Join-Path $ProjectDir $m.Dst
        $dstDir = Split-Path $dstPath -Parent
        New-Item -ItemType Directory -Force $dstDir | Out-Null
        Copy-Item -Force $m.Src $dstPath
    }
    # Ensure assets/textures exists
    New-Item -ItemType Directory -Force (Join-Path $ProjectDir "assets/textures") | Out-Null
}

$present = 0
foreach ($m in $Mappings) {
    $dstPath = Join-Path $ProjectDir $m.Dst
    if (Test-Path $dstPath) { $present++ } else { Write-Warning "Missing target: $($m.Dst)" }
}

if ($present -lt 35) {
    Write-Error "Only $present models present (< 35 required)"
    exit 1
}

Write-Host "ASSETS_OK ($present/$($Mappings.Count) .glb verified)"
exit 0
