class_name BlockRow
extends PanelContainer
## Jeden wiersz bloku w edytorze treningów (scena block_row.tscn). Węzły (Unique Name): IndexLabel,
## TypeOpt, MinSpin, SecSpin, ModeOpt, ValueSpin, WattsLabel, UpBtn, DownBtn, CopyBtn, DelBtn.

signal changed                      # zmieniono wartość (bez przebudowy listy)
signal rebuild_requested            # zmiana typu/trybu - trzeba odświeżyć listę
signal move_requested(delta: int)
signal copy_requested
signal delete_requested

@onready var index_lbl: Label = %IndexLabel
@onready var type_opt: OptionButton = %TypeOpt
@onready var min_spin: SpinBox = %MinSpin
@onready var sec_spin: SpinBox = %SecSpin
@onready var mode_opt: OptionButton = %ModeOpt
@onready var value_spin: SpinBox = %ValueSpin
@onready var watts_lbl: Label = %WattsLabel

var block: Dictionary


func setup(b: Dictionary, index: int, is_selected: bool) -> void:
    block = b
    index_lbl.text = "%d." % (index + 1)
    # kolorowy pasek z lewej = typ bloku; jaśniejsze tło = zaznaczony
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("26304d") if is_selected else UI.PANEL
    sb.border_width_left = 6
    sb.border_color = Workout.COLORS.get(String(b.type), UI.TEXT)
    sb.set_content_margin_all(6)
    add_theme_stylebox_override("panel", sb)
    # listy wyboru
    for t in Workout.TYPES:
        type_opt.add_item(Workout.NAMES[t])
    mode_opt.add_item("waty")
    mode_opt.add_item("% FTP")
    type_opt.selected = Workout.TYPES.find(String(b.type))
    var dur := int(b.duration)
    min_spin.value = floori(dur / 60.0)
    sec_spin.value = dur % 60
    var is_ftp := String(b.mode) == "ftp"
    mode_opt.selected = 1 if is_ftp else 0
    value_spin.max_value = 300 if is_ftp else 2000
    value_spin.suffix = "%" if is_ftp else " W"
    value_spin.value = float(b.value)
    _update_watts()
    # reakcje
    type_opt.item_selected.connect(_on_type)
    min_spin.value_changed.connect(func(_v): _on_duration())
    sec_spin.value_changed.connect(func(_v): _on_duration())
    value_spin.value_changed.connect(_on_value)
    mode_opt.item_selected.connect(_on_mode)
    %UpBtn.pressed.connect(func(): move_requested.emit(-1))
    %DownBtn.pressed.connect(func(): move_requested.emit(1))
    %CopyBtn.pressed.connect(func(): copy_requested.emit())
    %DelBtn.pressed.connect(func(): delete_requested.emit())


func _update_watts() -> void:
    watts_lbl.text = "= %d W" % int(round(Workout.block_watts(block, Settings.ftp())))


func _on_type(k: int) -> void:
    block["type"] = Workout.TYPES[k]
    changed.emit()
    rebuild_requested.emit()


func _on_duration() -> void:
    block["duration"] = maxi(5, int(min_spin.value) * 60 + int(sec_spin.value))
    changed.emit()


func _on_value(v: float) -> void:
    block["value"] = v
    _update_watts()
    changed.emit()


func _on_mode(k: int) -> void:
    var ftp := float(Settings.ftp())
    var to_ftp: bool = (k == 1)
    # przeliczamy wartość tak, aby moc w watach została taka sama
    var v := float(block.value)
    v = round(v / ftp * 100.0) if to_ftp else round(v / 100.0 * ftp)
    block["mode"] = "ftp" if to_ftp else "watts"
    block["value"] = v
    changed.emit()
    rebuild_requested.emit()
