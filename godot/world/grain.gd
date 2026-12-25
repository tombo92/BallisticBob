class_name Grain
extends RefCounted
## The surfaces that shaders put on what is painted: planks, tiles, masonry,
## grass, needles. tools/textures/make.py draws them; here they become two
## texture arrays per group, the picture itself and its bumps.

## What houses and things are made of. The order is the layer in the shader.
enum Kind { PLASTER, WOOD, TILES, MASONRY, METAL, CLOTH, BARK, ROCK, STRAW }

const BUILT := ["plaster", "wood", "tiles", "masonry", "metal", "cloth", "bark", "rock", "straw"]
const GROUND := ["grass", "forest", "cliff", "snow", "earth"]
const GREEN := ["fir", "leaves", "blades", "fern"]
## Kind -> how large one repeat of the picture is, in the units of Houses.
const SIZE := [0.7, 0.36, 0.3, 0.42, 0.62, 0.26, 0.24, 0.5, 0.34]

static var _made := {}
static var _means := {}  ## name of a picture -> its average colour


## The pictures of `names` as layers of one texture. With `bumps` their slopes
## instead, as a normal map.
static func layers(names: Array, bumps := false) -> Texture2DArray:
	var key := "%s%s" % [names[0], bumps]
	if not _made.has(key):
		var images: Array[Image] = []
		for name in names:
			var img := Image.new()
			img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/grain/%s.png" % name))
			if bumps:
				img.convert(Image.FORMAT_L8)
				img.bump_map_to_normal_map(5.0)
				img.convert(Image.FORMAT_RGB8)
			else:
				img.convert(Image.FORMAT_RGBA8 if names == GREEN else Image.FORMAT_RGB8)
			img.generate_mipmaps()
			images.append(img)
			if not bumps:
				var dot := img.duplicate() as Image
				dot.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
				var c := dot.get_pixel(0, 0)
				_means[name] = Vector3(c.r, c.g, c.b)
		var out := Texture2DArray.new()
		out.create_from_images(images)
		_made[key] = out
	return _made[key]


## The average colour of each picture.
static func means(names: Array) -> PackedVector3Array:
	layers(names)
	return PackedVector3Array(names.map(func(name: String) -> Vector3: return _means[name]))


## What is painted in `color` is made of, by the names of Paint. A lighter or
## darker shade of a colour is the same thing.
static func kind_of(color: Color) -> Kind:
	var best := Kind.PLASTER
	var nearest := 0.075
	for known in KINDS:
		var off := _hue(color).distance_to(_hue(known))
		if off < nearest:
			nearest = off
			best = KINDS[known]
	return best


static func _hue(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b) / maxf(0.01, maxf(c.r, maxf(c.g, c.b)))


const KINDS := {
	Paint.WOOD: Kind.WOOD, Paint.WOOD_DARK: Kind.WOOD, Paint.WOOD_PALE: Kind.WOOD, Paint.LOG: Kind.BARK,
	Paint.ROOF: Kind.TILES, Paint.ROOF_DARK: Kind.TILES,
	Color(0.85, 0.5, 0.3): Kind.TILES,
	Foundry.BRICK: Kind.MASONRY, Foundry.BRICK_DARK: Kind.MASONRY,
	Paint.RAUSCHER: Kind.ROCK, Paint.RAUSCHER_DARK: Kind.ROCK,
	Paint.STONE: Kind.MASONRY, Paint.STONE_DARK: Kind.MASONRY,
	Paint.METAL: Kind.METAL, Paint.METAL_DARK: Kind.METAL,
}
