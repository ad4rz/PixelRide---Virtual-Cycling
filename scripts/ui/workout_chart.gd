class_name WorkoutChart
extends Control
## Profil treningu: słupki bloków (szerokość = czas, wysokość = moc).
## Używany w podglądzie, w trakcie treningu (znacznik postępu) oraz w edytorze
## (editable = true: klik wybiera blok, przeciąganie myszką zmienia kolejność).

signal block_clicked(index: int)
signal block_moved(from_index: int, to_index: int)

var workout: Dictionary = {}
var ftp := 200
var editable := false
var selected := -1
var current := -1             # aktualnie wykonywany blok (ERG)
var position_s := -1.0        # znacznik postępu w sekundach (-1 = brak)
var _drag := -1
var _rects: Array = []


func _ready() -> void:
    if editable:
        mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func set_workout(w: Dictionary, p_ftp: int) -> void:
    workout = w
    ftp = p_ftp
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.1, 0.85))
    _rects.clear()
    var blocks: Array = workout.get("blocks", [])
    var total := Workout.total_seconds(workout)
    var font := get_theme_default_font()
    if blocks.is_empty() or total <= 0:
        draw_string(font, Vector2(14, size.y * 0.5), "Pusty trening - dodaj bloki", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.DIM)
        return
    var pad := 6.0
    var usable_w := size.x - pad * 2.0
    var top := 18.0
    var vmax := maxf(Workout.max_watts(workout, ftp), 100.0) * 1.15
    var x := pad
    for i in blocks.size():
        var b: Dictionary = blocks[i]
        var w := float(b.duration) / total * usable_w
        var watts := Workout.block_watts(b, ftp)
        var bh := watts / vmax * (size.y - top - 4.0)
        var r := Rect2(x, size.y - bh - 2.0, maxf(w - 1.0, 1.0), bh)
        _rects.append(Rect2(x, 0, w, size.y))
        var col: Color = Workout.COLORS.get(String(b.type), UI.TEXT)
        if current >= 0 and i < current:
            col = col.darkened(0.5)
        draw_rect(r, col)
        if i == current:
            draw_rect(r, Color.WHITE, false, 3.0)
        elif i == selected:
            draw_rect(r, UI.ACCENT, false, 3.0)
        if w > 46.0:
            draw_string(font, Vector2(x + 4, size.y - 8), "%dW" % int(round(watts)), HORIZONTAL_ALIGNMENT_LEFT, w - 6, 13, Color(0, 0, 0, 0.8))
        x += w
    draw_string(font, Vector2(pad, 13), "Czas: " + Workout.fmt_time(total), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.DIM)
    if position_s >= 0.0:
        var mx := pad + position_s / total * usable_w
        draw_line(Vector2(mx, top - 4), Vector2(mx, size.y), Color.WHITE, 2.0)


func _index_at(px: float) -> int:
    for i in _rects.size():
        var r: Rect2 = _rects[i]
        if px >= r.position.x and px < r.position.x + r.size.x:
            return i
    return -1


func _gui_input(e: InputEvent) -> void:
    if not editable:
        return
    if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
        if e.pressed:
            _drag = _index_at(e.position.x)
            if _drag >= 0:
                selected = _drag
                block_clicked.emit(_drag)
        else:
            _drag = -1
        queue_redraw()
    elif e is InputEventMouseMotion and _drag >= 0:
        var i := _index_at(e.position.x)
        if i >= 0 and i != _drag:
            block_moved.emit(_drag, i)
            _drag = i
            selected = i
