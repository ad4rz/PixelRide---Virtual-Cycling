class_name WorldThemes
extends RefCounted
## Motywy tła. Każdy motyw to folder z PNG: assets/backgrounds/<dir>/
## (sky, sun, stars, clouds, mountains_far, hills_mid, trees_far, trees_near, ground_far, ground_front, road, post).
## Nowy motyw: skopiuj folder, podmień PNG i dopisz wpis poniżej (sun_x/sun_y w pikselach grafiki).

const NAMES := ["Dzień", "Zachód słońca", "Noc"]

const THEMES := [
    {"dir": "day", "sun_x": 225, "sun_y": 16},
    {"dir": "sunset", "sun_x": 185, "sun_y": 58},
    {"dir": "night", "sun_x": 245, "sun_y": 14},
]
