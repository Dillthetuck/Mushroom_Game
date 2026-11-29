extends SceneTree
## Static atlas/sprite review for environments without a window server.
## Run: godot --headless --path . --script tools/render_map_preview.gd
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	var canvas := Image.create(1280,1600,false,Image.FORMAT_RGBA8)
	canvas.fill(Color("30452a"))
	for path in ["GroundLayer","GroundDetail","YSortGroup/PropsLayer"]:
		var layer: TileMapLayer = world.get_node(path)
		var cells := layer.get_used_cells()
		cells.sort_custom(func(a,b): return a.y < b.y)
		for cell in cells:
			var source: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(cell))
			var atlas := layer.get_cell_atlas_coords(cell)
			var rect := source.get_tile_texture_region(atlas)
			var img := source.texture.get_image()
			img.convert(Image.FORMAT_RGBA8)
			var origin := source.get_tile_data(atlas,0).texture_origin
			canvas.blend_rect(img,rect,cell*16+Vector2i(8,8)-rect.size/2-origin)
	for node in world.get_node("YSortGroup/Entities").get_children():
		for child in node.get_children():
			if child is Sprite2D and child.region_enabled:
				var img: Image = child.texture.get_image().get_region(child.region_rect)
				img.convert(Image.FORMAT_RGBA8)
				img.resize(roundi(img.get_width()*child.scale.x),roundi(img.get_height()*child.scale.y),Image.INTERPOLATE_NEAREST)
				canvas.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i(child.global_position)-img.get_size()/2)
	canvas.save_png("/tmp/mushroom_map_preview.png")
	print("Saved static map preview to /tmp/mushroom_map_preview.png (runtime shade and drawn landmarks excluded).")
	quit()
