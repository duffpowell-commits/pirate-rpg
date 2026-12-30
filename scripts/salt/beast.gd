extends Node3D
## One of the four things under the salt, on its own bones (tools/salt/beasts.py), playing its own clips
## (assets/salt/beast_clips.res, animated in tools/salt/make_beast_clips.gd). The sea fight only says what is
## happening: drive() every tick, and it holds still when nobody drives it.
## Nothing here can change a rule. The picture stays over the spot the guns aim at.
const Look = preload("res://scripts/salt/look.gd")
const CLIPS = preload("res://assets/salt/beast_clips.res")
@export var kind := "ravel"
var sk: Skeleton3D
var skin: MeshInstance3D
var player: AnimationPlayer
var doing := ""                        # swim, rise, rear, snap, hurt or sink (tests read this)
var ready_to_strike := 0.0             # 0 swimming, 1 reared right back
var drowned := 0.0
var _t := 0.0
var _wind := -1.0                      # how far through the warning its next blow is, or -1
var _awake := 0.0
var _seen := false
var _flash := 0.0


func _ready() -> void:
	var body: Node3D = (Look.piece("beast_%s.glb" % kind) as PackedScene).instantiate()
	add_child(body)
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	skin = body.find_children("*", "MeshInstance3D", true, false)[0]
	skin.material_override = Look.paint(kind + "_beast", Color.WHITE, {"rim": 0.22})
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	skin.extra_cull_margin = 1.5
	player = AnimationPlayer.new()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	body.add_child(player)
	player.add_animation_library("sea", CLIPS)
	_do("swim", 0.0)
	player.advance(0.0)


## Every tick of the sea fight. shown: on the surface. wind: 0 to 1 through the warning before a blow, or -1.
## One that is under the water has nothing to show for a warning but its wake, so it doesn't rear down there.
func drive(shown: bool, wind := -1.0) -> void:
	_awake = 0.12
	if drowned > 0.0: return
	_wind = minf(wind, 1.0) if shown and wind >= 0.0 else -1.0
	if shown and not _seen: _do("rise", 0.0)
	_seen = shown
	if _wind >= 0.0 and doing in ["swim", "rise", "snap"]: _do("rear", 0.18)
	elif _wind < 0.0 and doing == "rear": _do("snap" if ready_to_strike > 0.55 else "swim", 0.06)


## A broadside went home.
func hurt() -> void:
	_flash = 1.0
	if drowned == 0.0: _do("hurt", 0.05)


## Beaten: over on its side and down. True once there is nothing left to see.
func sink() -> bool:
	_awake = 0.12
	if drowned == 0.0:
		_do("sink", 0.15)
		drowned = 0.001
	return drowned >= 1.0


func _do(move: String, blend: float) -> void:
	doing = move
	_t = 0.0
	player.play("sea/%s_%s" % [kind, move], blend)


func _process(dt: float) -> void:
	_awake -= dt
	if _awake <= 0.0: return
	_t += dt
	var clip := player.get_animation("sea/%s_%s" % [kind, doing])
	if doing == "sink": drowned = clampf(_t / clip.length, 0.001, 1.0)
	elif doing == "rear": player.seek(_wind * clip.length, false)       # the blow lands as the clip ends
	elif doing != "swim" and _t >= clip.length: _do("rear" if _wind >= 0.0 else "swim", 0.2)
	ready_to_strike = maxf(_wind, 0.0) if doing == "rear" else 0.0
	_flash = maxf(0.0, _flash - dt / 0.55)
	skin.set_instance_shader_parameter("flash", _flash * _flash * 0.16)
	player.advance(dt)
