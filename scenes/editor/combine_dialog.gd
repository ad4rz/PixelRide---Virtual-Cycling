class_name CombineDialog
extends ConfirmationDialog
## Okno łączenia treningów (scena combine_dialog.tscn, korzeń: ConfirmationDialog).
## Węzły (Unique Name): SrcList, DstList, SumLabel, AddBtn, UpBtn, DownBtn, RemoveBtn, NameEdit.
## Po zatwierdzeniu emituje sygnał combined z nowym treningiem (zapisuje go edytor).

signal combined(workout: Dictionary)

@onready var src: ItemList = %SrcList
@onready var dst: ItemList = %DstList
@onready var sum_lbl: Label = %SumLabel
@onready var name_edit: LineEdit = %NameEdit
var _all: Array = []
var _chosen: Array = []


func _ready() -> void:
    ok_button_text = "Zapisz jako nowy trening"
    cancel_button_text = "Anuluj"
    confirmed.connect(_on_confirmed)
    src.item_activated.connect(_add)
    %AddBtn.pressed.connect(func():
        var s := src.get_selected_items()
        if not s.is_empty():
            _add(s[0]))
    %UpBtn.pressed.connect(func(): _move(-1))
    %DownBtn.pressed.connect(func(): _move(1))
    %RemoveBtn.pressed.connect(func():
        var s := dst.get_selected_items()
        if not s.is_empty():
            _chosen.remove_at(s[0])
            _refresh())


## Otwiera okno z listą zapisanych treningów.
func open(all: Array) -> void:
    _all = all
    _chosen.clear()
    src.clear()
    for w in all:
        src.add_item("%s  (%s)" % [w.name, Workout.fmt_time(Workout.total_seconds(w))])
    name_edit.text = "Połączony trening"
    _refresh()
    popup_centered(Vector2i(980, 560))


func _add(i: int) -> void:
    _chosen.append((_all[i] as Dictionary).duplicate(true))
    _refresh()


func _move(d: int) -> void:
    var s := dst.get_selected_items()
    if s.is_empty():
        return
    var i: int = s[0]
    var j := i + d
    if j < 0 or j >= _chosen.size():
        return
    var x: Variant = _chosen.pop_at(i)
    _chosen.insert(j, x)
    _refresh()
    dst.select(j)


func _refresh() -> void:
    dst.clear()
    var total := 0
    for w in _chosen:
        dst.add_item("%s  (%s)" % [w.name, Workout.fmt_time(Workout.total_seconds(w))])
        total += Workout.total_seconds(w)
    sum_lbl.text = "Razem: %s" % Workout.fmt_time(total)


func _on_confirmed() -> void:
    if _chosen.is_empty():
        return
    var n := name_edit.text.strip_edges()
    var w := Workout.new_workout(n if n != "" else "Połączony trening")
    for part in _chosen:
        for blk in part.blocks:
            w.blocks.append((blk as Dictionary).duplicate(true))
    combined.emit(w)
