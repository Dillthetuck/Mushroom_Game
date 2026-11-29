extends RefCounted
## One source of truth keeps world sprites and profile portraits paired.
const PROFILES := {
	"player": {"sheet": "Man", "portrait": 15, "name": "Forager"},
	"cook": {"sheet": "Old_man", "portrait": 13, "name": "Chef Bram"},
	"doctor": {"sheet": "Woman", "portrait": 16, "name": "Apothecary Mirel"},
	"elder": {"sheet": "Old_woman", "portrait": 14, "name": "Elsie", "lines": ["The old trails still lead to quiet groves. Look for gaps between the trees.", "Keep away from the eastern woods after the light fades. Even the birds go quiet there."]},
	"boy": {"sheet": "Boy", "portrait": 17, "name": "Finn", "lines": ["I followed the path all the way to the river! There's a boat, but it's tied up.", "Bram says I'm not allowed to untie it. Probably for the best."]},
	"girl": {"sheet": "Girl", "portrait": 18, "name": "Ada", "lines": ["There are little caves hidden under the cliffs. I found one behind the trees!", "The entrances are blocked, though. You can still find mushrooms in the clearings nearby."]}
}
static var textures: Dictionary = {}

static func profile(id: String) -> Dictionary:
	return PROFILES.get(id, PROFILES.player)

static func _texture(path: String) -> Texture2D:
	if not textures.has(path):
		textures[path] = load(path)
	return textures[path]

static func portrait(id: String) -> Texture2D:
	return _texture("res://assets/sprites/ui/character_portraits/Icons_%02d.png" % profile(id).portrait)

static func animate(sprite: Sprite2D, id: String, state: String, elapsed: float, fps: float = 7.0) -> void:
	var texture := _texture("res://assets/sprites/characters/villagers/%s_%s.png" % [profile(id).sheet,state])
	var frames: int = texture.get_width() / 48
	if sprite.texture != texture:
		sprite.frame = 0
		sprite.hframes = 1
		sprite.vframes = 1
		sprite.texture = texture
		sprite.hframes = frames
	# Source frames are 48px wide, but the standing pivot is at (12,48).
	# Mirroring the full frame also mirrors the transparent padding.
	sprite.offset = Vector2(-12 if sprite.flip_h else 12, -24)
	var next := int(elapsed*fps)
	sprite.frame = mini(next,frames-1) if state == "death" else next % frames
