extends Control
## Ustawienia. Węzły (Unique Name): RideView, FtpSpin, UnitsOpt, VolumeSlider, MusicSlider,
## FullscreenCheck, RiderOpt, ThemeOpt, ChartCheck, AutoConnectCheck, ConnectBtn, FolderBtn, BackBtn.
## Zmiany zapisują się od razu; tło pokazuje podgląd wybranego rowerzysty i motywu.

@onready var view: RideView = %RideView
@onready var ftp: SpinBox = %FtpSpin
@onready var units: OptionButton = %UnitsOpt
@onready var volume: HSlider = %VolumeSlider
@onready var music: HSlider = %MusicSlider
@onready var fullscreen: CheckBox = %FullscreenCheck
@onready var rider_opt: OptionButton = %RiderOpt
@onready var theme_opt: OptionButton = %ThemeOpt
@onready var chart_check: CheckBox = %ChartCheck
@onready var auto_check: CheckBox = %AutoConnectCheck


func _ready() -> void:
    view.apply_settings()
    view.set_motion(14.0, 70.0)
    # pozycje list wyboru pochodzą z danych (nie z sceny)
    units.add_item("Metryczne (km/h, km)")
    units.add_item("Imperialne (mph, mi)")
    for st in Rider.STYLES:
        rider_opt.add_item(st.name)
    for n in WorldThemes.NAMES:
        theme_opt.add_item(n)
    # stan początkowy
    ftp.value = Settings.ftp()
    units.selected = 1 if Settings.use_mph() else 0
    volume.value = float(Settings.data.volume)
    music.value = float(Settings.data.music_volume)
    fullscreen.button_pressed = bool(Settings.data.fullscreen)
    rider_opt.selected = int(Settings.data.rider_style)
    theme_opt.selected = int(Settings.data.world_theme)
    chart_check.button_pressed = bool(Settings.data.show_chart)
    auto_check.button_pressed = bool(Settings.data.auto_connect)
    # reakcje
    ftp.value_changed.connect(func(x): _save("ftp", int(x)))
    units.item_selected.connect(func(i): _save("units", "imperial" if i == 1 else "metric"))
    volume.value_changed.connect(func(x): _save("volume", x); Audio.apply_volumes())
    volume.drag_ended.connect(func(_c): Audio.play("go"))
    music.value_changed.connect(func(x): _save("music_volume", x); Audio.apply_volumes())
    fullscreen.toggled.connect(func(b): _save("fullscreen", b); Settings.apply())
    rider_opt.item_selected.connect(func(i): _save("rider_style", i); view.apply_settings())
    theme_opt.item_selected.connect(func(i): _save("world_theme", i); view.apply_settings())
    chart_check.toggled.connect(func(b): _save("show_chart", b))
    auto_check.toggled.connect(func(b): _save("auto_connect", b))
    %ConnectBtn.pressed.connect(func(): App.goto(App.CONNECT))
    %FolderBtn.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path("user://")))
    %BackBtn.pressed.connect(func(): App.goto(App.MENU))


func _save(key: String, value: Variant) -> void:
    Settings.data[key] = value
    Settings.save_settings()


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        App.goto(App.MENU)
