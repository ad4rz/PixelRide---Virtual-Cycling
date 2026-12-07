class_name Rider
extends Node2D
## Rowerzysta z boku, złożony z plików PNG:
##   assets/characters/rider_<styl>.png  - arkusz klatek pedałowania (kwadratowe klatki, kolejne kąty korby),
##                                         zawiera ramę, nogi, tułów i głowę (bez kół)
##   assets/bikes/wheel.png              - arkusz klatek obrotu koła (zakres 60 stopni, 6 szprych)
## Klatka pedałowania zależy od kadencji, klatka koła od prędkości.
## Środek dolnej krawędzi klatki rowerzysty = punkt styku z podłożem; 1 piksel grafiki = 4 px ekranu.
## Aby użyć własnej grafiki: podmień PNG (klatki kwadratowe, dowolna liczba klatek).

const S := 4
const WHEEL_SYM := PI / 3.0               # symetria koła (6 szprych)
const WHEEL_X := 18                       # odległość kół od środka (piksele grafiki)
const WHEEL_Y := -12                      # wysokość osi koła

const STYLES := [
    {"name": "Czerwony", "file": "red"},
    {"name": "Niebieski", "file": "blue"},
    {"name": "Zielony", "file": "green"},
    {"name": "Żółty", "file": "yellow"},
]

var cadence := 0.0
var speed_kmh := 0.0
var crank_angle := 0.0
var wheel_angle := 0.0
var style := 0:
    set(v):
        style = clampi(v, 0, STYLES.size() - 1)
        _sheet = load("res://assets/characters/rider_%s.png" % STYLES[style].file)

var _sheet: Texture2D
var _wheel: Texture2D


func _ready() -> void:
    _wheel = load("res://assets/bikes/wheel.png")
    style = int(Settings.data.rider_style)


func _process(dt: float) -> void:
    crank_angle = fposmod(crank_angle + cadence / 60.0 * TAU * dt, TAU)
    wheel_angle = fposmod(wheel_angle + speed_kmh / 3.6 * dt, TAU)   # zgodne z przesuwaniem tła
    queue_redraw()


func _draw() -> void:
    if _sheet == null or _wheel == null:
        return
    var fh := _sheet.get_height()
    var frames := _sheet.get_width() / fh
    var k := int(crank_angle / TAU * frames) % frames
    var wh := _wheel.get_height()
    var wframes := _wheel.get_width() / wh
    var wk := int(fposmod(wheel_angle, WHEEL_SYM) / WHEEL_SYM * wframes) % wframes
    # cień pod rowerem
    draw_rect(Rect2(-26 * S, 0, 52 * S, S), Color(0, 0, 0, 0.28))
    # koła
    for cx in [-WHEEL_X, WHEEL_X]:
        var dst := Rect2((cx - wh / 2) * S, (WHEEL_Y - wh / 2) * S, wh * S, wh * S)
        draw_texture_rect_region(_wheel, dst, Rect2(wk * wh, 0, wh, wh))
    # rama + rowerzysta
    draw_texture_rect_region(_sheet, Rect2(-fh / 2 * S, -fh * S, fh * S, fh * S), Rect2(k * fh, 0, fh, fh))
