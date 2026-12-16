extends "res://tests/pirate_drawn_region.gd"
## Finale-only visual checkpoint. End-to-end 20-seed verification must separately start as a new character.
const Sea=preload("res://scripts/pirate/nearwater_rules.gd")
const End=preload("res://scripts/pirate/finale_rules.gd")
const Options=preload("res://scripts/quality.gd")
var live_ticks:Array[float]=[]
var live_mark:=0


func run() -> void:
	var route:="words"
	var lower:=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): out_dir=a.trim_prefix("--shots=")
		elif a.begins_with("--war="): route=a.trim_prefix("--war=")
		elif a=="--low": lower=true
	var ready:=Voyage.new()
	ready.create(1,0,[1,1,0,0,1,0],1210)
	ready.step="answer"
	var captain:=ready.snapshot()
	captain["active_scene"]="nearwater"
	var file:=StateFile.new()
	file.path="user://pirate_voyage_v1.json"
	file.write(captain)
	var sea:=Sea.new()
	sea.open(0)
	sea.port=11
	sea.last_port=11
	sea.foot=Vector2(0,0.0)
	sea.fleet_done=true; sea.monster_done=true; sea.prize=true; sea.hold_upgraded=true
	sea.reputation=3 if route!="steel" else -2
	sea.bounty=925
	for i in 12:
		sea.visited.append(i)
		sea.stories[i]=3
	for key in sea.data["watch"]: sea.contracts_done.append(key)
	for name in sea.data["mates"]: sea.crew.append(name)
	file.path="user://pirate_nearwater_v1.json"
	file.write(sea.snapshot())
	file.free()
	change_scene_to_file("res://scenes/title.tscn")
	await frames(10)
	if not await click("CONTINUE VOYAGE"): quit(1); return
	await frames(12)
	Options.apply(self,0 if lower else 1)
	if not await click("READ THE LAST WATCH") or not await click("SAIL OUT TO THE LAST WATCH"): quit(1); return
	await frames(10)
	await shot("m6_navy_choice_"+route)
	var specs:=End.new()
	var outcome:Dictionary=specs.storybook["routes"][route]
	if not await click(str(outcome["title"]).to_upper()) or not await click("STEP ONTO THE PIER"): quit(1); return
	for i in outcome["actions"].size():
		var label_at:=str(outcome["labels"][i]).to_upper()
		if not await find_mark(label_at): quit(1); return
		if i==0:
			if route!="steel": await _frame_sample(route,lower)
			await _check_touch_set(label_at)
		if not await click(label_at): quit(1); return
	if route=="steel":
		await shot("m6_navy_duel_"+("low" if lower else "normal"))
		live_ticks.clear()
		live_mark=Time.get_ticks_usec()
		RenderingServer.frame_post_draw.connect(_sample_live_frame)
		for i in 34:
			if not buttons("READ THE FINAL CREDITS").is_empty(): break
			var reach := text_start("Range ")
			if not reach.is_empty() and float(reach.split(" ")[1])>1.55:
				await press_axis(Vector2(0,-1),8)
			if not buttons("PARRY").is_empty(): await click("PARRY")
			if not buttons("CUT").is_empty(): await click("CUT")
			await tick(9)
		RenderingServer.frame_post_draw.disconnect(_sample_live_frame)
		if live_ticks.size()<12: bad("too few actual rendered duel samples")
		else: _print_frame_samples("steel_duel",lower,live_ticks)
	if not await click("READ THE FINAL CREDITS"): quit(1); return
	await shot("m6_actual_credits_"+route)
	if not root.get_node("Subs").showing().is_empty(): bad("dialogue must not obscure closing screens")
	if text_start("FINAL CREDITS").is_empty():
		bad("never accept thin credits here")
	var current:=StateFile.new()
	current.path="user://pirate_finale_v1.json"
	var finished:=current.read()
	current.free()
	if finished.get("stage","")!="final_credits" or finished.get("ending","")=="" or finished.get("navy","")=="":
		bad("credits need real exact Navy outcome and ending IDs")
	print("PIRATE NAVY DRAWN PASS · route %s · actual ending %s · actual final credits" % [route,finished.get("ending","")])
	quit(1 if failed else 0)


func _frame_sample(which:String, low:bool) -> void:
	await frames(9)
	var values:Array[float]=[]
	var mark:=Time.get_ticks_usec()
	for i in 55:
		await RenderingServer.frame_post_draw
		var next:=Time.get_ticks_usec()
		values.append((next-mark)/1000.0)
		mark=next
	_print_frame_samples(which,low,values)


func _sample_live_frame() -> void:
	var now:=Time.get_ticks_usec()
	if live_ticks.size()<55: live_ticks.append((now-live_mark)/1000.0)
	live_mark=now


func _print_frame_samples(which:String, low:bool, values:Array[float]) -> void:
	values.sort()
	print("PIRATE NAVY PERF · %s · %s · %d drawn 1280x720 frames · median %.1f ms · p95 %.1f ms" % [which,"LOW" if low else "NORMAL",values.size(),values[int(float(values.size())*0.5)],values[int(float(values.size()-1)*0.95)]])


func _check_touch_set(label_at:String) -> void:
	for title in ["PAUSE",label_at]:
		var a:=buttons(title)
		if a.is_empty(): bad("missing enabled touch action: "+title); continue
		var box:Rect2=a[0].get_global_rect()
		if box.size.y<57 or box.size.x<180 or not Rect2(Vector2.ZERO,Vector2(1280,720)).encloses(box): bad("touch target out of 1280x720 viewport: "+title)
	print("PIRATE NAVY TOUCH · both physical controls >= 57 px high in the 1280x720 game viewport")
