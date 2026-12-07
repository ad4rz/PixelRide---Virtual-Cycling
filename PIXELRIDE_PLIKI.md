# PixelRide – gdzie jest który plik

## Co dostajesz
- **Wszystkie skrypty `.gd` (28)** – wyciągnięte 1:1 z Twojego repo (nic nie zmieniałem).
- **Wszystkie sceny `.tscn` (16)** – Twój zrzut ich nie zawierał, więc wygenerowałem je tak, żeby pasowały do `%UniqueName` w skryptach.
- `assets/ui/theme.tres` (motyw ze StyleBoxFlat) i `default_bus_layout.tres` (szyny Music/SFX).
- `project.godot` – Twój, bez zmian.

## Czego tu NIE ma (masz to w swoim repo)
- `addons/gdble/` (DLL) – skopiuj z oryginału. **Usuń** zagnieżdżony folder `GDBLE-ba8f…`.
- PNG (`assets/backgrounds`, `characters`, `bikes`, `ui/icons`, `ui/*.png`), font `PixelifySans.ttf`.
- Pliki dźwiękowe – scena `audio.tscn` ma 7 pustych `AudioStreamPlayer`; przypisz do nich pliki w Inspectorze (`MusicMenu`, `MusicRide`, `SfxClick`, `SfxTick`, `SfxGo`, `SfxFinish`, `SfxConnect`).

## Jak scalić z Twoim repo
Jeśli **masz już własne** `.tscn`/`theme.tres` – **nie nadpisuj ich** (skopiuj tylko brakujące). Jeśli nie masz – skopiuj wszystko na wierzch repo i otwórz w Godot.

## Mapa plików
| Plik | Rola |
|---|---|
| `scripts/trainer/ble_link.gd` | jedno połączenie BLE (FTMS, HR, ERG) – GDBLE 0.5.4 |
| `scripts/trainer/trainer_hub.gd` | **autoload `Trainer`**: skan, połączenia, symulator, ERG |
| `scripts/trainer/physics.gd` | prędkość z mocy |
| `scripts/trainer/sim_trainer.gd` | symulator trenażera |
| `scripts/data/settings.gd` | **autoload `Settings`** |
| `scripts/data/storage.gd` | **autoload `Storage`** (historia, treningi) |
| `scripts/data/app.gd` | **autoload `App`** (zmiana scen) |
| `scripts/data/ride_recorder.gd` | zapis próbek jazdy |
| `scripts/freeride/ride_screen.gd` | baza ekranów jazdy |
| `scripts/freeride/rider.gd` | rowerzysta z PNG |
| `scripts/freeride/scrolling_world.gd` | tło z paralaksą |
| `scripts/freeride/world_themes.gd` | motywy tła |
| `scripts/ui/*.gd` | `audio, hud, hud_stat, stat_card, power_chart, workout_chart, ui` |
| `scripts/workout/*.gd` | `workout, workout_runner, sample_workouts` |
| `scenes/<ekran>/<ekran>.gd` + `.tscn` | ekrany: menu, connect, freeride, erg, erg_select, editor, settings, history, summary |
| `scenes/freeride/ride_view.tscn` | widok z boku (World + Rider) |
| `scenes/ui/{hud,hud_stat,stat_card}.tscn` | elementy interfejsu |
| `scenes/editor/{block_row,combine_dialog}.tscn` | elementy edytora |
| `scenes/audio/audio.tscn` | **autoload `Audio`** |

## Autoloady (już w `project.godot`)
`Settings`, `Storage`, `App`, `Audio` (scena), `Trainer`.

## Co sprawdziłem
Wszystkie sceny wczytują się i uruchamiają bez błędów w Godot **4.5** headless, z zastępczymi PNG i fontem oraz bez GDBLE (ścieżka „brak wtyczki”). **Nie testowałem** z prawdziwym GDBLE, trenażerem D500 ani w Godot 4.7, ani wyglądu (układ scen jest prosty i do poprawienia w edytorze).
