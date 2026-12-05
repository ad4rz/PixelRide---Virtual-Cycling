class_name PowerChart
extends Control
## Wykres mocy (słupki 3 px - styl pikselowy). Tryb "okno" pokazuje ostatnie N sekund,
## tryb pełny - całą jazdę. Opcjonalnie rysuje linię celu mocy (ERG).

var power: Array = []
var target: Array = []
var window := 0                 # >0: tylko ostatnie N próbek
var show_labels := true


func set_series(p: Array, t: Array = []) -> void:
    power = p
    target = t
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.1, 0.8))
    var n_all := power.size()
    var slots := window if window > 0 else maxi(n_all, 2)
    var start := maxi(0, n_all - window) if window > 0 else 0
    var vmax := 150.0
    for i in range(start, n_all):
        vmax = maxf(vmax, float(power[i]))
        if i < target.size():
            vmax = maxf(vmax, float(target[i]))
    vmax = ceil(vmax * 1.1 / 50.0) * 50.0
    var h := size.y
    var font := get_theme_default_font()
    # siatka co 100 W (lub 50 W przy małej skali)
    var step := 100.0 if vmax > 300.0 else 50.0
    var g := step
    while g < vmax:
        var y := h - g / vmax * h
        draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.08), 1.0)
        if show_labels:
            draw_string(font, Vector2(4, y - 2), "%d W" % int(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.35))
        g += step
    if n_all == 0:
        return
    var bars := maxi(int(size.x / 3.0), 1)
    var per_bar := float(slots) / bars
    for b in bars:
        var i0 := start + int(b * per_bar)
        var i1 := mini(start + int((b + 1) * per_bar), n_all)
        if i1 <= i0:
            i1 = i0 + 1
        if i0 >= n_all:
            break
        var sum := 0.0
        var cnt := 0
        var tsum := 0.0
        for i in range(i0, mini(i1, n_all)):
            sum += float(power[i])
            cnt += 1
            if i < target.size():
                tsum += float(target[i])
        var avg := sum / maxf(cnt, 1)
        var bh := avg / vmax * h
        var x := b * 3.0
        var col := Color("3ddc84")
        if tsum > 0.0:
            var tavg := tsum / maxf(cnt, 1)
            var dev := absf(avg - tavg) / maxf(tavg, 1.0)
            col = UI.GOOD if dev <= 0.1 else (UI.WARN if dev <= 0.25 else UI.BAD)
            var ty := h - tavg / vmax * h
            draw_rect(Rect2(x, ty - 1, 3, 3), UI.ACCENT)
        draw_rect(Rect2(x, h - bh, 2, bh), col)
