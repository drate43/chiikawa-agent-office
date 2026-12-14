extends RefCounted

# Small painted signs. Paths share a 24-unit grid and the same outline as the map's shop signs.
const ART := {
	"album": '<rect x="3" y="5" width="17" height="16" rx="2.5" fill="#e99a7e"/><rect x="5.5" y="2.5" width="16" height="16" rx="2.5" fill="#fffdf6"/><path d="M8 15l4-5 3 3 2-2 2 4Z" fill="#8cc4a1"/><circle cx="16.8" cy="7.2" r="1.7" fill="#f5bd64"/>',
	"journal": '<path d="M6 3h12q3 0 3 3v13q0 2-3 2H6q-3 0-3-3V6q0-3 3-3Z" fill="#9dd4c0"/><path d="M7 3v18M3 8h2M3 16h2"/><path d="M15 3h3v7l-1.5-1.5L15 10Z" fill="#ffb38b"/><path d="M11 13h6m-6 3h4"/>',
	"venue": '<path d="M4 10v10h16V10M3 10l2-6h14l2 6" fill="#ffdda0"/><path d="M3 10q0 5 6 2 3 3 6 0 6 3 6-2Z" fill="#e7a08d"/><path d="M10 20v-5h4v5" fill="#fcf5df"/><path d="M9 5l-1 4m7-4 1 4"/>',
	"residents": '<path d="M2 19v-1a6 6 0 0 1 12 0v1Z" fill="#f1ae92"/><circle cx="8" cy="8" r="4.3" fill="#ffdfaa"/><path d="M15 13q7-1 7 6h-6" fill="#96c3ce"/><path d="M15 5a3.6 3.6 0 1 1 0 7" fill="#fff3c8"/>',
	"settings": '<path d="M10 2h4l.7 2.9 2 .9 2.6-1.1 2 3.6-2.1 2v3.4l2.1 2-2 3.6-2.6-1.1-2 .9L14 22h-4l-.7-2.9-2-.9-2.6 1.1-2-3.6 2.1-2v-3.4l-2.1-2 2-3.6 2.6 1.1 2-.9Z" fill="#b3c9d4"/><circle cx="12" cy="12" r="3.6" fill="#fff8e4"/>',
	"sessions": '<path d="M5 3h14q3 0 3 3v9q0 3-3 3h-7l-6 4v-4H5q-3 0-3-3V6q0-3 3-3Z" fill="#9fcfdc"/><path d="M6 8l3 3-3 3m6 0h5"/>',
	"map": '<path d="M2 6l7-3 6 3 7-3v15l-7 3-6-3-7 3Z" fill="#ffdda1"/><path d="M9 3v15l6 3V6Z" fill="#a6d0a3"/><path d="M19 9c0 3-4 6-4 6s-4-3-4-6a4 4 0 0 1 8 0Z" fill="#ea9275"/><circle cx="15" cy="9" r="1.4" fill="#fff" stroke="none"/>',
	"observe": '<path d="M2 12Q12-3 22 12 12 27 2 12Z" fill="#fffef5"/><circle cx="12" cy="12" r="5" fill="#98cfc0"/><circle cx="12" cy="12" r="2" fill="#62453c" stroke="none"/><circle cx="14" cy="10" r="1.3" fill="#fff" stroke="none"/>',
	"decor": '<path d="M3 8l9-5 9 5v9l-9 5-9-5Z" fill="#efb679"/><path d="M3 8l9 5 9-5-9-5Z" fill="#ffdf9e"/><path d="M12 13v9m-5-16 9 5v4"/>',
	"restore": '<path d="M2 11l10-9 10 9M5 9v12h14V9l-7-6Z" fill="#f4b88f"/><path d="M8 14h8m-4-4v8" stroke="#fff9e7" stroke-width="3"/>',
	"garden": '<path d="M12 20V11M12 17q-8 1-9-6 7-1 9 6Zm0 3q2-7 9-6-1 7-9 6Z" fill="#9ece84"/><path d="M9 5q3-7 6 0 8 0 3 5 1 6-6 3-7 3-6-3-5-5 3-5Z" fill="#f7a597"/><circle cx="12" cy="8" r="2" fill="#ffe692"/>',
	"meal": '<path d="M3 12q2 9 9 9t9-9Z" fill="#9acbd4"/><path d="M3 12q1-5 5-5 4-6 8 0 4 0 5 5Z" fill="#fff9eb"/><path d="M12 10l8-8m-5 8 7-6"/>',
	"close": '<path d="M6 6l12 12m0-12L6 18" stroke-width="2.8"/>',
	"leaf": '<path d="M5 18Q0 6 21 3q0 19-16 15Z" fill="#a2ce83"/><path d="M3 21l12-12m-5 5v-4m1 3h4"/>',
	"materials": '<path d="M11 20q2-7-1-11m2 4Q0 13 2 4q10 0 10 9Zm0-3Q12 2 22 3q0 9-10 9Z" fill="#99c787"/><path d="M5 21q2-7 7-5 5-2 7 5Z" fill="#e2ae7c"/>',
	"sun": '<circle cx="12" cy="12" r="5.6" fill="#ffcf65"/><path d="M12 1v2m0 18v2M1 12h2m18 0h2M4 4l1.5 1.5m13 13L20 20M4 20l1.5-1.5m13-13L20 4"/>',
	"moon": '<path d="M20 15A9 9 0 1 1 9 3q-1 12 11 12Z" fill="#ffda7b"/><path d="M17 3v6m-3-3h6"/>',
	"rain": '<path d="M6 14A4 4 0 0 1 6 6q6-8 11 0 10 5 1 8Z" fill="#aed4e5"/><path d="M7 17l-2 4m8-4-2 4m8-4-2 4" stroke="#4685ab" stroke-width="2.4"/>',
	"basket": '<path d="M6 11q1-15 12 0"/><path d="M4 10h16l-2 11H6Z" fill="#f3bf7b"/><path d="M2 10h20M4 15h16M9 13v6m6-6v6"/>',
	"cushion": '<path d="M3 5q4-2 9 0 5-2 9 0-2 7 0 14-4 2-9 0-5 2-9 0 2-7 0-14Z" fill="#efaba2"/><path d="M3 5l3 3m15 11-3-3M3 19l3-3M21 5l-3 3"/><circle cx="12" cy="12" r="1.4" fill="#ffe2ac"/>',
	"tidy": '<path d="M3 7h18v4H3Zm2 4v9h14v-9" fill="#a5c7d5"/><path d="M8 7V4h8v3m-6 7h4"/>',
}

static var _textures: Dictionary[String, Texture2D] = {}


static func draw_icon(key: String) -> Texture2D:
	if not ART.has(key):
		return null
	if not _textures.has(key):
		_textures[key] = texture(18, 18, 24, 24, ART[key])
	return _textures[key]


static func texture(width: int, height: int, grid_width: int, grid_height: int, paths: String) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><g stroke="#624737" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.7" fill="none">%s</g></svg>' % [
		width, height, grid_width, grid_height, paths]
	var image := Image.new()
	if image.load_svg_from_string(svg, 3.0) != OK:
		return null
	image.resize(width, height, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)
