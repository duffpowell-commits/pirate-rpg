extends SceneTree
## Builds assets/salt/clips.res: the shared skeleton's real sword and walking clips (Quaternius UAL 1 + 2,
## CC0, already in assets/models), trimmed to the bones Salt's people have. Run after changing PICK:
##   godot --headless --path . --script tools/salt/make_clips.gd
const PICK := {
	"idle": "1/Idle", "walk": "1/Walk", "run": "1/Jog_Fwd", "talk": "1/Idle_Talking", "fold": "2/Idle_FoldArms",
	"ready": "1/Sword_Idle", "cut_a": "2/Sword_Regular_A", "cut_b": "2/Sword_Regular_B", "cut_c": "2/Sword_Regular_C",
	"chop": "1/Sword_Attack", "heavy": "2/Sword_Heavy_Combo", "block": "2/Sword_Block", "dash": "2/Sword_Dash", "roll": "1/Roll",
	"hurt": "1/Hit_Chest", "hurt_head": "1/Hit_Head", "stagger": "2/Idle_Shield_Break", "knock": "2/Hit_Knockback", "fall": "1/Death01",
	"yes": "2/Yes", "no": "2/Idle_No", "take": "1/Interact"}


func _init() -> void:
	var have := {}
	var pack := {}
	for i in 2:
		var root: Node = (load("res://assets/models/ual%d_standard.glb" % (i + 1)) as PackedScene).instantiate()
		pack[str(i + 1)] = root.find_children("*", "AnimationPlayer", true, false)[0]
	var body: Node = (load("res://assets/salt/lo/captain.glb") as PackedScene).instantiate()
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		have[sk.get_bone_name(i)] = true
	var lib := AnimationLibrary.new()
	for id in PICK:
		var part: PackedStringArray = PICK[id].split("/")
		var src: Animation = (pack[part[0]] as AnimationPlayer).get_animation(part[1])
		var out := Animation.new()
		out.length = src.length
		for t in src.get_track_count():
			var bone := str(src.track_get_path(t)).get_slice(":", 1)
			var kind := src.track_get_type(t)
			if not have.has(bone) or bone == "root":
				continue
			if kind != Animation.TYPE_ROTATION_3D and not (kind == Animation.TYPE_POSITION_3D and bone == "pelvis"):
				continue
			var n := out.add_track(kind)
			out.track_set_path(n, NodePath("Skeleton3D:" + bone))
			for k in src.track_get_key_count(t):
				out.track_insert_key(n, src.track_get_key_time(t, k), src.track_get_key_value(t, k))
		lib.add_animation(id, out)
	print("CLIPS ", ResourceSaver.save(lib, "res://assets/salt/clips.res", ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list().size())
	quit()
