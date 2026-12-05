class_name SimTrainer
extends Node
## SYMULATOR trenażera - wyłącznie do testów interfejsu bez sprzętu.
## Całkowicie oddzielony od prawdziwej komunikacji BLE (ble_link.gd).
## W Freeride moc ustawia się strzałkami ^/v, w ERG symulator "trzyma" cel mocy.

signal data(power: int, cadence: float, speed_kmh: float, hr: int)

var active := false          # czy "jedziemy" (poza jazdą moc spada do zera)
var target_power := -1       # cel ERG, -1 = tryb ręczny
var manual_power := 120

var _p := 0.0
var _cad := 0.0
var _hr := 70.0
var _t := 0.0


func _process(dt: float) -> void:
    var goal := 0.0
    if active:
        goal = float(target_power) if target_power >= 0 else float(manual_power)
    _p = lerpf(_p, goal, clampf(dt * 1.2, 0.0, 1.0))      # bezwładność
    var power := 0.0
    if _p > 5.0:
        power = maxf(0.0, _p + randf_range(-1.0, 1.0) * (_p * 0.02 + 1.0))
    var cad_goal := 0.0
    if _p > 5.0:
        cad_goal = clampf(62.0 + _p * 0.14, 60.0, 105.0)
    _cad = lerpf(_cad, cad_goal, clampf(dt * 1.5, 0.0, 1.0))
    var hr_goal := 68.0 + (_p * 0.42 if active else 0.0)
    _hr = lerpf(_hr, hr_goal, clampf(dt * 0.05, 0.0, 1.0))
    _t += dt
    if _t >= 0.25:
        _t = 0.0
        var cad_out := 0.0 if _cad < 1.0 else _cad + randf_range(-1.0, 1.0)
        data.emit(int(round(power)), cad_out, Physics.speed_kmh(_p), int(round(_hr)))
