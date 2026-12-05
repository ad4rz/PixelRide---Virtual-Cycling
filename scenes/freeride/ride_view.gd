class_name RideView
extends Node2D
## Widok jazdy z boku (scena ride_view.tscn): węzły World (tło) i Rider (rowerzysta).
## Ekran ustawia tylko prędkość i kadencję - reszta (przesuwanie, pedałowanie) dzieje się tutaj.

@onready var world: ScrollingWorld = $World
@onready var rider: Rider = $Rider
var speed_kmh := 0.0


func set_motion(speed: float, cadence: float) -> void:
    speed_kmh = speed
    rider.speed_kmh = speed
    rider.cadence = cadence


func apply_settings() -> void:
    rider.style = int(Settings.data.rider_style)
    world.apply_theme(int(Settings.data.world_theme))


func _process(dt: float) -> void:
    world.advance(speed_kmh / 3.6 * dt * ScrollingWorld.PX_PER_M)
