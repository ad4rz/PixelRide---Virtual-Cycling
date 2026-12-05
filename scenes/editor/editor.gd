extends Control
## Workout Editor: tworzenie, edycja, duplikowanie i ŁĄCZENIE treningów.
## Węzły (Unique Name): List, NewBtn, DupBtn, DelBtn, CombineBtn, NameEdit, DirtyLabel,
## Chart (WorkoutChart), AddWarmup, AddSteady, AddInterval, AddRest, AddCooldown, RowsBox,
## BackBtn, TotalLabel, SaveBtn, ConfirmDialog, CombineDialog (instancja combine_dialog.tscn).
## Zmiany zapisują się przyciskiem "Zapisz" lub automatycznie przy przełączeniu treningu/wyjściu.

const ROW_SCENE := preload("res://scenes/editor/block_row.tscn")

@onready var list: ItemList = %List
@onready var name_edit: LineEdit = %NameEdit
@onready var dirty_lbl: Label = %DirtyLabel
@onready var chart: WorkoutChart = %Chart
@onready var rows_box: VBoxContainer = %RowsBox
@onready var total_lbl: Label = %TotalLabel
@onready var save_btn: Button = %SaveBtn
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog
@onready var combine_dialog: CombineDialog = %CombineDialog

var workouts: Array = []
var cur: Dictionary = {}
var dirty := false
var sel := -1                      # zaznaczony blok


func _ready() -> void:
    chart.editable = true
    chart.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    chart.block_clicked.connect(_select)
    chart.block_moved.connect(_on_block_moved)
    list.item_selected.connect(_on_select)
    name_edit.text_changed.connect(func(_t): _mark_dirty())
    %NewBtn.pressed.connect(_new)
    %DupBtn.pressed.connect(_duplicate)
    %DelBtn.pressed.connect(_delete)
    %CombineBtn.pressed.connect(func(): combine_dialog.open(Storage.list_workouts()))
    combine_dialog.combined.connect(_on_combined)
    save_btn.pressed.connect(_save)
    %BackBtn.pressed.connect(_leave)
    # przyciski dodawania bloków: tekst i kolor wynikają z typu bloku
    var add_buttons := {"warmup": %AddWarmup, "steady": %AddSteady, "interval": %AddInterval,
        "rest": %AddRest, "cooldown": %AddCooldown}
    for type in add_buttons:
        var b: Button = add_buttons[type]
        b.text = "+ " + Workout.NAMES[type]
        b.add_theme_color_override("font_color", Workout.COLORS[type])
        b.pressed.connect(_add_block.bind(type))
    _reload("")


# ------------------------------------------------------------ lista / wybór
func _reload(select_id: String) -> void:
    workouts = Storage.list_workouts()
    list.clear()
    var idx := -1
    for i in workouts.size():
        var w: Dictionary = workouts[i]
        list.add_item("%s  (%s)" % [w.name, Workout.fmt_time(Workout.total_seconds(w))])
        if String(w.id) == select_id:
            idx = i
    if idx < 0 and not workouts.is_empty():
        idx = 0
    if idx >= 0:
        list.select(idx)
        cur = workouts[idx].duplicate(true)
    else:
        cur = {}
    dirty = false
    sel = -1
    _rebuild()


func _on_select(i: int) -> void:
    _save_if_dirty()
    _reload(String(workouts[i].id))


func _save_if_dirty() -> void:
    if dirty and not cur.is_empty():
        _save_current()


func _save_current() -> void:
    var n := name_edit.text.strip_edges()
    cur["name"] = n if n != "" else "Bez nazwy"
    Storage.save_workout(cur)
    dirty = false


func _save() -> void:
    if cur.is_empty():
        return
    _save_current()
    _reload(String(cur.id))


func _leave() -> void:
    _save_if_dirty()
    App.goto(App.MENU)


func _mark_dirty() -> void:
    dirty = true
    dirty_lbl.text = "• niezapisane zmiany"


# ------------------------------------------------------------ operacje na treningach
func _new() -> void:
    _save_if_dirty()
    var w := Workout.new_workout("Nowy trening")
    Storage.save_workout(w)
    _reload(String(w.id))
    name_edit.grab_focus()
    name_edit.select_all()


func _duplicate() -> void:
    if cur.is_empty():
        return
    _save_if_dirty()
    var c := Storage.duplicate_workout(cur)
    _reload(String(c.id))


func _delete() -> void:
    if cur.is_empty():
        return
    UI.ask(confirm_dialog, "Usunąć trening „%s”?" % cur.name, _do_delete, "Usuń", "Anuluj")


func _do_delete() -> void:
    Storage.delete_workout(String(cur.id))
    cur = {}
    _reload("")


func _on_combined(w: Dictionary) -> void:
    Storage.save_workout(w)
    _reload(String(w.id))


# ------------------------------------------------------------ bloki
func _add_block(type: String) -> void:
    if cur.is_empty():
        return
    cur.blocks.append(Workout.default_block(type))
    sel = cur.blocks.size() - 1
    _mark_dirty()
    _rebuild()


func _select(i: int) -> void:
    sel = i
    _rebuild_rows()


func _on_block_moved(from_i: int, to_i: int) -> void:
    var b: Dictionary = cur.blocks.pop_at(from_i)
    cur.blocks.insert(to_i, b)
    sel = to_i
    _mark_dirty()
    _rebuild()


func _move(d: int, i: int) -> void:
    var j := i + d
    if j < 0 or j >= cur.blocks.size():
        return
    var b: Dictionary = cur.blocks.pop_at(i)
    cur.blocks.insert(j, b)
    sel = j
    _mark_dirty()
    _rebuild()


func _copy_block(i: int) -> void:
    cur.blocks.insert(i + 1, (cur.blocks[i] as Dictionary).duplicate(true))
    sel = i + 1
    _mark_dirty()
    _rebuild()


func _remove_block(i: int) -> void:
    cur.blocks.remove_at(i)
    sel = -1
    _mark_dirty()
    _rebuild()


func _changed() -> void:
    _mark_dirty()
    chart.queue_redraw()
    _update_total()


func _update_total() -> void:
    if cur.is_empty():
        total_lbl.text = ""
        return
    total_lbl.text = "Czas: %s   •   bloków: %d   •   FTP: %d W" % [Workout.fmt_time(Workout.total_seconds(cur)), cur.blocks.size(), Settings.ftp()]


# ------------------------------------------------------------ odświeżanie widoku
func _rebuild() -> void:
    var has := not cur.is_empty()
    name_edit.editable = has
    save_btn.disabled = not has
    name_edit.text = String(cur.get("name", "")) if has else ""
    dirty_lbl.text = "• niezapisane zmiany" if dirty else ""
    chart.set_workout(cur, Settings.ftp())
    _rebuild_rows()
    _update_total()


func _rebuild_rows() -> void:
    chart.selected = sel
    chart.queue_redraw()
    for c in rows_box.get_children():
        rows_box.remove_child(c)
        c.queue_free()
    if cur.is_empty():
        return
    for i in cur.blocks.size():
        var row: BlockRow = ROW_SCENE.instantiate()
        rows_box.add_child(row)          # najpierw do drzewa (żeby węzły potomne były gotowe)
        row.setup(cur.blocks[i], i, i == sel)
        row.changed.connect(_changed)
        row.rebuild_requested.connect(_select.bind(i))
        row.move_requested.connect(_move.bind(i))
        row.copy_requested.connect(_copy_block.bind(i))
        row.delete_requested.connect(_remove_block.bind(i))


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and not name_edit.has_focus():
        _leave()
