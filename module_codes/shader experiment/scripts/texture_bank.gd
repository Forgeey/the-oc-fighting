extends RefCounted
## Mipmaps are opt-in for this experiment, not a modification to shared PNG imports.
var _originals: Dictionary = {}
var _filtered: Dictionary = {}

func get_art(path: String, filtered: bool) -> Texture2D:
	if not _originals.has(path):
		_originals[path] = load(path)
	if not filtered:
		return _originals[path]
	if not _filtered.has(path):
		var image: Image = _originals[path].get_image()
		image.generate_mipmaps()
		_filtered[path] = ImageTexture.create_from_image(image)
	return _filtered[path]
