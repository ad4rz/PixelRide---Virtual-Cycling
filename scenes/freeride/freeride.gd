extends RideScreen
## Tryb Freeride: swobodna jazda. Dodatkowy węzeł w scenie: Chart (PowerChart).

@onready var chart: PowerChart = %Chart
var _hist: Array = []
var _hist_t := 0.0


func _ready() -> void:
    setup("Freeride", "freeride")
    chart.visible = bool(Settings.data.show_chart)
    chart.window = 180          # ostatnie 3 minuty
    Trainer.ride_started(false)


func on_tick(dt: float) -> void:
    if paused or not chart.visible:
        return
    _hist_t += dt
    if _hist_t >= 1.0:
        _hist_t -= 1.0
        _hist.append(Trainer.get_power())
        chart.set_series(_hist)
