class_name HourlyAtmosphere
extends Node

const HOURS: Array[float] = [0.0, 3.0, 5.0, 6.0]
const FOG_DENSITY: Array[float] = [0.045, 0.072, 0.104, 0.050]
const FOG_COLORS: Array[Color] = [
	Color(0.25, 0.19, 0.12), Color(0.13, 0.18, 0.32),
	Color(0.30, 0.095, 0.13), Color(0.32, 0.22, 0.14),
]
const SCREEN_GRADES: Array[Color] = [
	Color(1.10, 1.02, 0.92), Color(0.89, 0.96, 1.15),
	Color(1.15, 0.88, 0.94), Color(1.06, 0.99, 0.92),
]

@onready var _world := get_node_or_null("../WorldEnvironment") as WorldEnvironment
@onready var _container := get_node_or_null("../..") as SubViewportContainer
var _post: ShaderMaterial = null
var _gs: Node = null
var _last_hour: float = -1.0


func _ready() -> void:
	_gs = get_node_or_null("/root/GameState")
	if _container != null:
		_post = _container.material as ShaderMaterial
	if _world != null and _world.environment != null:
		_world.environment = _world.environment.duplicate() as Environment
		apply_hour(0.0)


func _process(_delta: float) -> void:
	if _gs != null and _gs.shift_active:
		var hour: float = clampf(float(_gs.in_game_hours), 0.0, 6.0)
		if not is_equal_approx(hour, _last_hour):
			apply_hour(hour)


static func sample(hour: float) -> Dictionary:
	var time: float = clampf(hour, HOURS[0], HOURS[-1])
	var segment: int = mini(maxi(HOURS.bsearch(time, false) - 1, 0), HOURS.size() - 2)
	var mix_factor: float = smoothstep(HOURS[segment], HOURS[segment + 1], time)
	return {
		"grade": SCREEN_GRADES[segment].lerp(SCREEN_GRADES[segment + 1], mix_factor),
		"fog_color": FOG_COLORS[segment].lerp(FOG_COLORS[segment + 1], mix_factor),
		"fog_density": lerpf(FOG_DENSITY[segment], FOG_DENSITY[segment + 1], mix_factor),
	}


func apply_hour(hour: float) -> void:
	_last_hour = hour
	var palette: Dictionary = sample(hour)
	if _world != null and _world.environment != null:
		_world.environment.fog_light_color = palette["fog_color"]
		_world.environment.fog_density = palette["fog_density"]
	if _post != null:
		var grade: Color = palette["grade"]
		_post.set_shader_parameter(&"shift_color_grade", Vector3(grade.r, grade.g, grade.b))
