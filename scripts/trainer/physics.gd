class_name Physics
extends RefCounted
## Szacowanie prędkości z mocy (gdy trenażer nie podaje prędkości, oraz w symulatorze).

const MASS := 85.0     # kg rowerzysta + rower
const CRR := 0.004
const CDA := 0.36
const RHO := 1.2
const G := 9.81


static func speed_kmh(watts: float) -> float:
    if watts < 5.0:
        return 0.0
    var lo := 0.0
    var hi := 30.0
    for i in 24:  # bisekcja
        var v := (lo + hi) * 0.5
        var p := v * (CRR * MASS * G + 0.5 * RHO * CDA * v * v) / 0.97
        if p < watts:
            lo = v
        else:
            hi = v
    return lo * 3.6
