extends Control
## Historia jazd. Węzły (Unique Name): Tree, BackBtn, DeleteBtn, OpenBtn, ConfirmDialog.

@onready var tree: Tree = %Tree
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog
var entries: Array = []


func _ready() -> void:
    # kolumny tabeli (dane, nie wygląd)
    tree.columns = 8
    tree.column_titles_visible = true
    tree.hide_root = true
    tree.select_mode = Tree.SELECT_ROW
    var heads := ["Data", "Nazwa", "Czas", "Dystans", "Śr. moc", "Maks. moc", "Śr. kadencja", "Śr. tętno"]
    var widths := [190, 330, 100, 110, 100, 110, 120, 110]
    for i in 8:
        tree.set_column_title(i, heads[i])
        tree.set_column_custom_minimum_width(i, widths[i])
        tree.set_column_expand(i, i == 1)
    tree.item_activated.connect(_open)
    %OpenBtn.pressed.connect(_open)
    %DeleteBtn.pressed.connect(_delete)
    %BackBtn.pressed.connect(func(): App.goto(App.MENU))
    _fill()


func _fill() -> void:
    tree.clear()
    var r := tree.create_item()
    entries = Storage.list_history()
    for e in entries:
        var it := tree.create_item(r)
        var hr := int(e.get("avg_hr", 0))
        var nm := String(e.get("name", ""))
        if bool(e.get("simulated", false)):
            nm += " (symulacja)"
        var cells := [String(e.get("date", "")), nm, Workout.fmt_time(float(e.get("duration_s", 0))),
            "%.2f %s" % [Settings.dist_value(float(e.get("distance_km", 0))), Settings.dist_unit()],
            "%d W" % int(e.get("avg_power", 0)), "%d W" % int(e.get("max_power", 0)),
            "%d rpm" % int(e.get("avg_cadence", 0)), ("%d bpm" % hr) if hr > 0 else "--"]
        for i in 8:
            it.set_text(i, cells[i])
    if entries.is_empty():
        var it := tree.create_item(r)
        it.set_text(1, "Brak zapisanych jazd - zakończ jazdę, aby pojawiła się tutaj.")


func _selected_index() -> int:
    var it := tree.get_selected()
    if it == null or entries.is_empty():
        return -1
    return it.get_index()


func _open() -> void:
    var i := _selected_index()
    if i < 0:
        return
    App.last_summary = entries[i]
    App.summary_back = App.HISTORY
    App.goto(App.SUMMARY)


func _delete() -> void:
    var i := _selected_index()
    if i < 0:
        return
    var id := String(entries[i].get("id", ""))
    UI.ask(confirm_dialog, "Usunąć tę jazdę z historii?", _do_delete.bind(id), "Usuń", "Anuluj")


func _do_delete(id: String) -> void:
    Storage.delete_history(id)
    _fill()


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        App.goto(App.MENU)
