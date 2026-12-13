extends Node

const ROOT = "user://pixelorama_mcp/"
var box = ""
var api
var elapsed = 0.0
var heartbeat = 0.0

func _ready():
	api = get_node("/root/ExtensionsApi")
	box = ROOT + str(OS.get_process_id()) + "/"
	DirAccess.make_dir_recursive_absolute(box)
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("Pixelorama MCP ready ", box)

func _exit_tree():
	if box != "":
		DirAccess.remove_absolute(box + "alive")

func _process(delta):
	elapsed += delta
	heartbeat += delta
	if elapsed < 0.10 or box == "":
		return
	elapsed = 0.0
	if heartbeat >= 1.0:
		heartbeat = 0.0
		var marker = FileAccess.open(box + "alive", FileAccess.WRITE)
		if marker:
			marker.close()
	for file in DirAccess.get_files_at(box):
		if not file.ends_with(".req") or not file.left(-4).is_valid_hex_number(false):
			continue
		var path = box + file
		var input = FileAccess.open(path.get_basename()+".part", FileAccess.READ)
		if not input:
			continue
		var req = JSON.parse_string(input.get_as_text()) if input.get_length() < 2000000 else null
		input.close()
		if DirAccess.remove_absolute(path) != OK:
			continue
		if not req is Dictionary or req.get("expires",0) < Time.get_unix_time_from_system():
			continue
		var result = dispatch(req.tool, req.args, file.left(-4))
		var out = FileAccess.open(path + ".out", FileAccess.WRITE)
		if out:
			out.store_string(JSON.stringify(result))
			out.close()
			var done = FileAccess.open(path + ".done", FileAccess.WRITE)
			if done:
				done.close()
		break

func info(p):
	var layers = []
	var durations = []
	for layer in p.layers:
		layers.append({"name":layer.name,"locked":layer.is_locked_in_hierarchy(),"visible":layer.is_visible_in_hierarchy()})
	for fr in p.frames:
		durations.append(fr.duration)
	return {"project":str(OS.get_process_id())+"-"+str(p.get_instance_id()),"name":p.name,
		"width":p.size.x,"height":p.size.y,"fps":p.fps,"frames":p.frames.size(),"layers":layers,
		"frame":p.current_frame,"layer":p.current_layer,"durations":durations,"api":api.get_api_version()}

func composite(p, f):
	var img = Image.create(p.size.x,p.size.y,false,Image.FORMAT_RGBA8)
	get_node("/root/DrawingAlgos").blend_layers(img,p.frames[f])
	return img

func dispatch(tool, a, ticket):
	var pr = api.project
	var p = pr.current_project
	if tool == "status":
		return info(p)
	if tool == "new":
		if not a.name.is_valid_filename() or int(a.width)*int(a.height)>4194304:
			return {"error":"Invalid name or canvas too large"}
		var frames: Array[Frame] = []
		p = pr.new_project(frames,a.name,Vector2(a.width,a.height))
		p.fps = float(a.get("fps",8))
		pr.current_project = p
		return info(p)
	if a.get("project","") != info(p).project:
		return {"error":"Active project changed. Call status."}
	var f = int(a.get("frame",p.current_frame))
	var l = int(a.get("layer",p.current_layer))
	if f<0 or l<0 or f>=p.frames.size() or l>=p.layers.size():
		return {"error":"Frame or layer out of range (zero based)"}
	var cel = p.frames[f].cels[l]
	match tool:
		"add_frame":
			if p.frames.size() >= 512:
				return {"error":"Frame limit"}
			pr.add_new_frame(p.frames.size()-1)
			pr.select_cels([[p.frames.size()-1,l]])
		"add_layer":
			if p.layers.size() >= 128:
				return {"error":"Layer limit"}
			pr.add_new_layer(p.layers.size()-1,a.name)
			pr.select_cels([[f,p.layers.size()-1]])
		"select":
			pr.select_cels([[f,l]])
		"draw", "read_pixel":
			if cel.get_class_name() != "PixelCel":
				return {"error":"Requires a pixel cel"}
			var img = cel.get_image()
			if tool == "read_pixel":
				if int(a.x)>=p.size.x or int(a.y)>=p.size.y:
					return {"error":"Outside canvas"}
				var pos = Vector2i(a.x,a.y)-cel.offset
				if not Rect2i(Vector2i.ZERO,img.get_size()).has_point(pos):
					return {"rgba":"00000000"}
				return {"rgba":img.get_pixelv(pos).to_html(true)}
			if p.layers[l].is_locked_in_hierarchy() or cel.link_set != null or p.is_indexed():
				return {"error":"Locked, linked or indexed cel"}
			var bounds = Rect2i()
			var edits = []
			for r in a.rects:
				var rect = Rect2i(int(r.x),int(r.y),int(r.get("w",1)),int(r.get("h",1)))
				if not Rect2i(Vector2i.ZERO,p.size).encloses(rect) or not Color.html_is_valid(r.color):
					return {"error":"Invalid bounds or color"}
				bounds = rect if edits.is_empty() else bounds.merge(rect)
				edits.append([rect,Color.html(r.color)])
			if bounds.merge(Rect2i(cel.offset,img.get_size())).get_area()>16777216:
				return {"error":"Edit area too large"}
			var before = {}
			var after = {}
			var cels: Array[BaseCel] = [cel]
			p.serialize_cel_undo_data(cels,before)
			cel.ensure_canvas_rect_in_bounds(bounds.position,bounds.size)
			for edit in edits:
				img.fill_rect(Rect2i(edit[0].position-cel.offset,edit[0].size),edit[1])
			p.serialize_cel_undo_data(cels,after)
			var history = p.undo_redo
			history.create_action("Draw")
			p.deserialize_cel_undo_data(after,before)
			history.add_do_method(cel.update_texture)
			history.add_undo_method(cel.update_texture)
			history.add_do_method(get_node("/root/Global").undo_or_redo.bind(false))
			history.add_undo_method(get_node("/root/Global").undo_or_redo.bind(true))
			history.commit_action()
		"preview":
			if p.size.x*p.size.y>4194304:
				return {"error":"Preview too large"}
			return {"png":Marshalls.raw_to_base64(composite(p,f).save_png_to_buffer())}
		"export":
			var n = p.frames.size()
			var cols = mini(n,int(a.get("columns",mini(8,n))))
			var rows = ceili(float(n)/cols)
			var size = p.size * Vector2i(cols,rows)
			if n>256 or size.x>8192 or size.y>8192 or size.x*size.y>16777216:
				return {"error":"Export exceeds 256 frames, 8192 per side or 16 MP"}
			var folder = ROOT+"exports/"+ticket+"/"
			if DirAccess.make_dir_recursive_absolute(folder)!=OK:
				return {"error":"Cannot create export directory"}
			var sheet = Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
			for i in n:
				var im = composite(p,i)
				sheet.blit_rect(im,Rect2i(Vector2i.ZERO,p.size),Vector2i(i%cols,floori(float(i)/cols))*p.size)
				if im.save_png(folder+"frame_%04d.png"%i)!=OK:
					return {"error":"Frame write failed"}
			if sheet.save_png(folder+"sheet.png")!=OK:
				return {"error":"Sheet write failed"}
			var data = info(p)
			data.merge({"directory":ProjectSettings.globalize_path(folder),"columns":cols,"rows":rows})
			return data
		_:
			return {"error":"Unsupported tool"}
	return info(p)
