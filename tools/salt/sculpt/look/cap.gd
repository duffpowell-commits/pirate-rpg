extends SceneTree
# -- outdir prefix tier moments(comma)
const V=preload("res://scripts/pirate/voyage.gd")
var out; var pre
func _initialize(): go.call_deferred()
func write(path,d): var f=FileAccess.open(path,FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
func fr(n): for i in n: await physics_frame
func shot(n): 
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg"%[out,pre,n],0.92)
	print("OK ",n," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func voy(step,role=2):
	var v=V.new(); v.create(0,role,[1,1,1,0,0,0],7)
	if step in ["fight"]: v.step="challenge"; v.set_rival("watcher"); v.act("challenge")
	else: v.step=step
	return v
func open(scene):
	var p=(load(scene) as PackedScene).instantiate(); root.add_child(p); await fr(30); return p
func shut(p): p.queue_free(); await fr(3)
func put(step,pos,opp=[0,-3.8],role=2,enemy=""):
	var v=voy(step,role)
	if enemy!="": v.step="challenge"; v.set_rival(enemy); v.act("challenge")
	var s=v.snapshot(); s["active_scene"]="spine"; s["world_position"]=pos; s["opponent_position"]=opp; write("user://pirate_voyage_v1.json",s)
	return await open("res://scenes/pirate/spine.tscn")
func fin():
	var S=load("res://scripts/pirate/finale_rules.gd").new(); var v=voy("answer"); S.captain=v.snapshot(); S.route="steel"; S.stage="duel"; S.foot=Vector2(-.3,.6); S.rival_foot=Vector2(.3,-.7); S.stage_step=S.storybook["routes"]["steel"]["actions"].size(); S.duel=V.new(); S.duel.restore(S.captain); S.duel.step="challenge"; S.duel.set_rival("high_seal"); S.duel.act("challenge")
	write("user://pirate_finale_v1.json",S.snapshot()); return await open("res://scenes/pirate/finale.tscn")
func go():
	var a=OS.get_cmdline_user_args(); out=a[0]; pre=a[1]; root.size=Vector2i(1560,720); root.msaa_3d=Viewport.MSAA_4X
	if ResourceLoader.exists("res://scripts/salt/look.gd"): load("res://scripts/salt/look.gd").force=a[2]
	for m in a[3].split(","):
		match m:
			"port": var p=await put("brief",[0,2.6]); await shot(m); await shut(p)
			"near": var p=await put("brief",[-.9,-2.2]); await shot(m); await shut(p)
			"left": var p=await put("brief",[-6.0,6]); await shot(m); await shut(p)
			"right": var p=await put("brief",[6.5,-1]); await shot(m); await shut(p)
			"back": var p=await put("brief",[0,12]); await shot(m); await shut(p)
			"duel":
				var p=await put("fight",[-.3,.4],[.4,-.8]); 
				for i in 400:
					if p.voyage.sword_telegraph() and p.voyage.danger_clock<.2: break
					await physics_frame
				await shot(m); await shut(p)
			"gunner": var p=await put("fight",[-.3,.4],[.4,-.8],1,"breaker"); await shot(m); await shut(p)
			"deck": var p=await put("answer",[0,2.6],[0,-5.6]); await shot(m); await shut(p)
			"bow": var p=await put("answer",[-1,-5],[0,-5.6]); await shot(m); await shut(p)
			"stern": var p=await put("answer",[1,9.5],[0,-5.6]); await shot(m); await shut(p)
			"sada": var p=await put("cast_off",[-.9,-2.2]); await shot(m); await shut(p)
			"slate": var p=await fin(); await fr(20); await shot(m); await shut(p)
			"creator": 
				var d=DirAccess.open("user://"); d.remove("pirate_voyage_v1.json"); root.set_meta("pirate_fresh_creator",true); var p=await open("res://scenes/pirate/spine.tscn"); await shot(m); await shut(p)
			"fight_sea","far_sea","ravel","ravel_low":
				var L=load("res://scripts/pirate/nearwater_rules.gd").new(); L.open(2,0); L.arrive(0); L.port=-1; L.boat=Vector2(8,-33) if m=="fight_sea" else Vector2(4,-160); L.yaw=2.75; L.speed=8.0
				if m=="far_sea": L.hull_kind=2
				if m.begins_with("ravel"): L.boat=Vector2(-8,-60); L.begin("monster"); L.target=L.boat+Vector2(6.0,-7.0); L.foe_yaw=0.3
				if m=="fight_sea": L.boat=Vector2(10,-36); L.begin("fleet"); L.target=L.boat+Vector2(5.5,-9.5); L.foe_yaw=1.9
				write("user://pirate_nearwater_v1.json",L.snapshot()); write("user://pirate_voyage_v1.json",voy("answer").snapshot()); var p=await open("res://scenes/pirate/nearwater.tscn")
				for i in 24: p.logbook.speed=8.0; await physics_frame
				if m.begins_with("ravel"):
					for i in 400:
						if p.logbook.surfaced()==(m=="ravel"): break
						await physics_frame
					await fr(24)
				print("battle ",p.logbook.battle," target ",p.logbook.target," boat ",p.logbook.boat); await shot(m); await shut(p)
			"knuckle","tinwake","sea":
				var L=load("res://scripts/pirate/nearwater_rules.gd").new(); L.open(2,0); L.arrive({"knuckle":1,"tinwake":0,"sea":0}[m])
				if m=="sea": L.port=-1; L.boat=Vector2(4,-14); L.yaw=0.0
				write("user://pirate_nearwater_v1.json",L.snapshot()); write("user://pirate_voyage_v1.json",voy("answer").snapshot()); var p=await open("res://scenes/pirate/nearwater.tscn"); await fr(30); await shot(m); await shut(p)
	quit()
