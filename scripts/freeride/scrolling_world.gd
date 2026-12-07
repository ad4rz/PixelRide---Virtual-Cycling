class_name ScrollingWorld
extends Node2D
## Przesuwane tło z paralaksą złożone z plików PNG (assets/backgrounds/<motyw>/*.png).
## 1 piksel grafiki = 4 piksele ekranu (ekran 1280x720 = 320x180 pikseli grafiki).
## Każda warstwa to pas PNG zapętlany poziomo, przesuwany z własną prędkością (factor).

const W := 1280
const S := 4                     # skala grafiki
const HORIZON := 380             # = 95 px grafiki
const ROAD_TOP := 516            # = 129 px grafiki
const ROAD_BOTTOM := 572
const RIDER_Y := 548             # linia, na której stoją koła rowerzysty
const PX_PER_M := 48.0           # ile pikseli ekranu = 1 metr jazdy
const LAYERS := ["sky", "sun", "stars", "clouds", "mountains_far", "hills_mid", "trees_far",
    "trees_near", "ground_far", "ground_front", "road", "post"]

var scroll := 0.0
var cfg: Dictionary = {}
var tex: Dictionary = {}


func _ready() -> void:
    apply_theme(int(Settings.data.world_theme))


func apply_theme(id: int) -> void:
    cfg = WorldThemes.THEMES[clampi(id, 0, WorldThemes.THEMES.size() - 1)]
    tex.clear()
    for n in LAYERS:
        var p := "res://assets/backgrounds/%s/%s.png" % [cfg.dir, n]
        if ResourceLoader.exists(p):
            tex[n] = load(p)
    queue_redraw()


func advance(px: float) -> void:
    scroll += px
    queue_redraw()


## Rysuje pas PNG zapętlony poziomo. y_art - pozycja pionowa w pikselach grafiki.
func _tile(layer: String, y_art: int, factor: float) -> void:
    var t: Texture2D = tex.get(layer)
    if t == null:
        return
    var w := t.get_width() * S
    var h := t.get_height() * S
    var x := -fposmod(floorf(scroll * factor), w)
    while x < W:
        draw_texture_rect(t, Rect2(x, y_art * S, w, h), false)
        x += w


func _draw() -> void:
    if tex.is_empty():
        return
    var sky: Texture2D = tex.get("sky")
    if sky:
        draw_texture_rect(sky, Rect2(0, 0, W, HORIZON), false)
    _tile("stars", 0, 0.01)
    var sun: Texture2D = tex.get("sun")
    if sun:
        draw_texture_rect(sun, Rect2(cfg.sun_x * S, cfg.sun_y * S, sun.get_width() * S, sun.get_height() * S), false)
    _tile("clouds", 20, 0.06)
    _tile("mountains_far", 33, 0.10)
    _tile("hills_mid", 55, 0.25)
    _tile("ground_far", 95, 0.8)
    _tile("trees_far", 79, 0.5)
    _tile("trees_near", 69, 0.85)
    _tile("ground_front", 143, 1.0)
    _tile("road", 129, 1.0)
    var post: Texture2D = tex.get("post")
    if post:
        var cell := 320
        var first := int(floor(scroll / cell))
        for i in range(first, first + int(W / cell) + 2):
            draw_texture_rect(post, Rect2(i * cell - scroll, 120 * S, post.get_width() * S, post.get_height() * S), false)
