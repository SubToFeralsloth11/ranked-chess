class_name RankEmblem
extends Control
## Procedural rank badge: tier-coloured shield, tier piece, division pips.

const TIER_GLYPH := ["♟", "♟", "♞", "♝", "♜", "♛", "♚", "♚"]

var rating := 800:
	set(v):
		rating = v
		queue_redraw()
var unranked := false:
	set(v):
		unranked = v
		queue_redraw()
var shine := 0.0


func _init(r: int = 800, sz: float = 64.0) -> void:
	rating = r
	custom_minimum_size = Vector2(sz, sz * 1.12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	if Ranks.tier_index(rating) >= 5 and size.x >= 40.0 and is_visible_in_tree():
		shine = fmod(shine + dt * 0.5, 1.0)
		queue_redraw()


func _shield(w: float, h: float, inset: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cx := w * 0.5
	var top := inset
	var l := inset
	var r := w - inset
	pts.append(Vector2(cx, top))
	pts.append(Vector2(r, top + h * 0.12))
	pts.append(Vector2(r, top + h * 0.5))
	for i in range(1, 12):
		var t := i / 12.0
		var a := Vector2(r, top + h * 0.5)
		var c := Vector2(r, h * 0.88)
		var b := Vector2(cx, h - inset)
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	pts.append(Vector2(cx, h - inset))
	for i in range(1, 12):
		var t := i / 12.0
		var a := Vector2(cx, h - inset)
		var c := Vector2(l, h * 0.88)
		var b := Vector2(l, top + h * 0.5)
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	pts.append(Vector2(l, top + h * 0.5))
	pts.append(Vector2(l, top + h * 0.12))
	return pts


func _draw() -> void:
	var w := size.x
	var h := size.y
	var t := Ranks.tier(rating)
	var c: Color = t["color"] if not unranked else Color("#6b7080")
	var g: Color = t["glow"] if not unranked else Color("#9aa0b8")
	draw_colored_polygon(_shield(w, h, 0.0), c.darkened(0.45))
	draw_colored_polygon(_shield(w, h, w * 0.06), c)
	var inner := _shield(w, h, w * 0.14)
	draw_colored_polygon(inner, c.darkened(0.2))
	# Top highlight band.
	var hl := PackedVector2Array()
	for p in inner:
		if p.y < h * 0.42:
			hl.append(p)
	if hl.size() >= 3:
		draw_colored_polygon(hl, Color(g, 0.25))
	if shine > 0.0 and w >= 40.0:
		var x := lerpf(-w * 0.3, w * 1.3, shine)
		draw_line(Vector2(x - h * 0.3, h), Vector2(x + h * 0.3, 0), Color(1, 1, 1, 0.22), w * 0.12)
	var f := UI.font(900)
	var glyph: String = "?" if unranked else TIER_GLYPH[Ranks.tier_index(rating)]
	var fs := int(h * 0.46)
	var gs := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var gp := Vector2((w - gs.x) * 0.5, h * 0.5 + fs * 0.32)
	draw_string(f, gp + Vector2(0, 2), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.35))
	draw_string(f, gp, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if not unranked else Color("#d0d4e0"))
	if unranked:
		return
	var div := Ranks.division(rating)
	var pips := 0 if div == 0 else 4 - div
	for i in pips:
		var px := w * 0.5 + (i - (pips - 1) * 0.5) * w * 0.16
		draw_circle(Vector2(px, h * 0.8), w * 0.05, Color.WHITE)
	if Ranks.tier_index(rating) == Ranks.TIERS.size() - 1:
		draw_string(f, Vector2(w * 0.5 - w * 0.1, h * 0.88), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, int(w * 0.22), Color.WHITE)
