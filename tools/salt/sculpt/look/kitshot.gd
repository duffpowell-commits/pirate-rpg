extends SceneTree
# -- out tier kit : each prop of a kit in a grid, plain front view
const O="/home/user/work/out/"
func _initialize(): go.call_deferred()
func go():
	var a=OS.get_cmdline_user_args(); var W=load("res://scripts/salt/weather.gd"); var Look=load("res://scripts/salt/look.gd"); Look.force="hi"
	root.size=Vector2i(1560,1000); root.msaa_3d=Viewport.MSAA_4X
	root.add_child(W.new("dawn",false)); var cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=5.0; cam.far=700; root.add_child(cam); cam.make_current()
	var f=FileAccess.open(O+a[1]+".bin",FileAccess.READ); var nv=f.get_32(); var nf=f.get_32(); var V=f.get_buffer(nv*12).to_float32_array(); var N=f.get_buffer(nv*12).to_float32_array(); var U=f.get_buffer(nv*8).to_float32_array(); f.get_buffer(nv*16); var I=f.get_buffer(nf*12).to_int32_array()
	var pv=PackedVector3Array(); var pn=PackedVector3Array(); var pu=PackedVector2Array()
	for i in nv: pv.append(Vector3(V[i*3],V[i*3+1],V[i*3+2])); pn.append(Vector3(N[i*3],N[i*3+1],N[i*3+2])); pu.append(Vector2(U[i*2],U[i*2+1]))
	var arr=[]; arr.resize(Mesh.ARRAY_MAX); arr[0]=pv; arr[1]=pn; arr[Mesh.ARRAY_TEX_UV]=pu; arr[Mesh.ARRAY_INDEX]=I
	var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); var mi=MeshInstance3D.new(); mi.mesh=m; var mat=StandardMaterial3D.new(); mat.albedo_texture=ImageTexture.create_from_image(Image.load_from_file(O+a[1]+"_col.png")); mat.roughness=1.0; mi.material_override=mat; root.add_child(mi)
	var sheet=Image.create(1560,1040,false,Image.FORMAT_RGB8); var n=int(a[2])
	for k in n:
		root.size=Vector2i(520,346); var at=Vector3(14*k,1.3,0); var wide=float(a[3].split(",")[k]); cam.size=wide; cam.look_at_from_position(at+Vector3(3.2,2.6,9),at+Vector3(0,0.35,0)); for i in 3: await process_frame
		await RenderingServer.frame_post_draw; var im=root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im,Rect2i(0,0,520,346),Vector2i((k%3)*520,(k/3)*346))
	sheet.save_jpg(a[0],0.9); print("OK"); quit()
