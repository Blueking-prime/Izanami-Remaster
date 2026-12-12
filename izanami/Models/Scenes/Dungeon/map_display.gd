extends TextureRect

class_name DungeonMapDisplay

var image: Image
var player_coord: Vector2
@export var pixel_scale: int = 4

func update_player_indicator(coord: Vector2):
	coord = Vector2i(coord)
	if player_coord == coord: return

	if player_coord: set_scaled_pixel(player_coord, Color.PINK)
	set_scaled_pixel(coord, Color.HOT_PINK)
	player_coord = coord

	if texture is ImageTexture:
		texture.update(image)

func set_scaled_pixel(coord: Vector2i, colour: Color):
	var x := coord.x * pixel_scale
	var y := coord.y * pixel_scale

	for i in range(x, x + pixel_scale):
		for j in range(y, y + pixel_scale):
			image.set_pixel(i, j, colour)


func update_map_display(walls, treasure_tiles, start: Vector2i, stop: Vector2i):
	if start: set_scaled_pixel(start, Color.GREEN)
	if stop: set_scaled_pixel(stop, Color.BLUE)

	for i in walls:
		set_scaled_pixel(i, Color.WHITE)

	for i in treasure_tiles:
		set_scaled_pixel(i, Color.GOLD)

	if texture is ImageTexture:
		texture.update(image)
