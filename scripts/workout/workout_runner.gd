class_name WorkoutRunner
extends RefCounted
## Silnik treningu ERG: pilnuje czasu, aktualnego bloku i docelowej mocy.
## Nie zna trenażera - ekran ERG odczytuje target_watts() i wysyła je do trenażera.

signal block_changed(index: int)
signal finished

var workout: Dictionary          # kopia treningu (czasy bloków można zmieniać w trakcie)
var ftp := 200
var index := 0
var block_elapsed := 0.0
var total_elapsed := 0.0
var original_total := 0.0
var intensity := 1.0             # mnożnik intensywności (np. 1.05 = +5%)
var done := false


func _init(w: Dictionary, p_ftp: int) -> void:
    workout = w.duplicate(true)
    ftp = p_ftp
    original_total = float(Workout.total_seconds(workout))
    if workout.blocks.is_empty():
        done = true


func block() -> Dictionary:
    return workout.blocks[mini(index, workout.blocks.size() - 1)]


func next_block() -> Dictionary:
    if index + 1 < workout.blocks.size():
        return workout.blocks[index + 1]
    return {}


func block_duration() -> float:
    return float(block().duration)


func block_remaining() -> float:
    return maxf(0.0, block_duration() - block_elapsed)


func target_watts() -> int:
    if done:
        return 0
    return int(round(Workout.block_watts(block(), ftp) * intensity))


func watts_of(b: Dictionary) -> int:
    return int(round(Workout.block_watts(b, ftp) * intensity))


## Pozycja w treningu w sekundach (do znacznika na wykresie).
func position_s() -> float:
    var t := 0.0
    for i in index:
        t += float(workout.blocks[i].duration)
    return t + block_elapsed


func completed_pct() -> int:
    if original_total <= 0.0:
        return 0
    return int(round(minf(1.0, total_elapsed / original_total) * 100.0))


func tick(dt: float) -> void:
    if done:
        return
    block_elapsed += dt
    total_elapsed += dt
    if block_elapsed >= block_duration():
        _advance()


func skip() -> void:
    if done:
        return
    # skrócenie pomijanego bloku do tego, co faktycznie przejechano
    workout.blocks[index].duration = maxi(1, int(block_elapsed))
    _advance()


## Wydłuż/skróć bieżący blok (minimum 10 s).
func adjust_time(delta_s: int) -> void:
    if done:
        return
    var d: int = int(block().duration) + delta_s
    workout.blocks[index].duration = maxi(10, d)
    if block_elapsed >= block_duration():
        _advance()


func _advance() -> void:
    if index + 1 >= workout.blocks.size():
        done = true
        block_elapsed = block_duration()
        finished.emit()
        return
    index += 1
    block_elapsed = 0.0
    block_changed.emit(index)
