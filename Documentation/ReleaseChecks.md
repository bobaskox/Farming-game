# Wydawanie Greenhill Farm

## 1. Poprawność i zapis

Użyj wersji Godot wskazanej w `.github/workflows/godot-web.yml`. Z głównego katalogu po przygotowaniu zasobów wykonaj poniższe polecenia w Bash. Wybierz BASE jako SHA ostatniego zielonego wydania main. Porównanie zmian plików obejmuje commity do HEAD.

```bash
set -euo pipefail
python3 Tools/prepare_kenney.py
godot --headless --path GodotProject --editor --import
for test in farm_regression architecture halfling_home nature_preview full_farm
do
  godot --headless --path GodotProject --script "$PWD/Tests/$test.gd"
done
python3 -B Tools/test_release_gate.py
python3 Tools/release_gate.py "${BASE:?Set BASE to the latest successful release SHA}"
```

Sprawdź komunikaty PASS i brak błędów silnika. Test architektury uruchamia też menu_layout. CI wymaga zmian w wykonywanym teście poprawności i release_performance przy zmianie skryptów, scen, zasobów tekstowych, shaderów i ustawień projektu. To kontrola minimalna. Osoba przeglądająca kod ocenia, czy przypadki rzeczywiście sprawdzają każdą nową mechanikę. Nowe zestawy najpierw podłącz do workflow oraz listy FUNCTIONAL.

## 2. Czas operacji

GitHub pobiera ostatni udany przebieg workflow dla main. Identyczny skrypt mierzy oba projekty na tym samym serwerze, naprzemiennie zmieniając kolejność. Porównujemy medianę ilorazów czasów trzech par. Jeżeli przekroczy limit lub budżet, wykonujemy jeszcze dwie pary i oceniamy wszystkie pięć. Dozwolony wzrost wynosi maksymalnie 10%. Brak wyniku, duplikat, błąd silnika, nieprawidłowa liczba lub brak wersji odniesienia zatrzymuje publikację.

| Scenariusz CPU | Budżet mediany |
|---|---:|
| Krok podczas chodzenia, zwykła / pełna farma | 3 / 6 ms |
| Zapis z walidacją i obsługą kopii | 10 ms |
| Otwarcie i zamknięcie menu bez zapisu | 100 ms |
| Pełne zagrody i obsadzone pola podczas deszczu lub śniegu | 12 ms na krok |
| Wołanie, głaskanie i odświeżanie licznika bez zapisu | 5 ms |

Są to początkowe limity projektu. Test bez obrazu mierzy logikę CPU. Nie mierzy czasu renderowania, pracy GPU, wyświetlenia menu ani trwałego zapisu IndexedDB. Cele dla pomiarów na urządzeniach to 16,67 ms na klatkę przy 60 FPS oraz 33,33 ms przy 30 FPS. Do sprawdzenia ręcznie pozostają pamięć podczas długiej sesji i płynność na starszym sprzęcie.

## 3. Raport i publikacja

W GitHub Actions otwórz Godot Web build and Pages. Podsumowanie zawiera tabelę wyników. Artefakt performance z numerem przebiegu i próby zawiera performance.json, oba identyfikatory commitów, pomiary każdej pary i wynik. Raporty porównań są przechowywane do 90 dni, również gdy przekroczono limit. Porównuj kolejne wydania pod kątem małych wzrostów. Limit procentowy dotyczy poprzedniej udanej wersji, a limity bezwzględne działają niezależnie.

Po pomiarach CI sprawdza eksporty i ponowne wczytanie obu gier w Chromium. Tylko pomyślny build na main uruchamia deploy. Porównaj commit z godot/release.json i sandbox/release.json po wdrożeniu. Reguła dotyczy publikacji tym workflow. Nie blokuje wysyłania commitów na main.

### Halfling husbandry

The Hills slot uses the existing poultry, cattle and sheep fields for ducks, goats and Curlylings. No schema or item IDs change. Old Hills slots have no occupied buildings in these categories. Loading one leaves progression intact. Human and legacy saves keep their original species. Pond visitors do not occupy paid places.

Run full_farm for locked purchases, construction, delivery, care, products, incubation, pregnancies, birth, and save isolation. menu_layout exercises Hills controls in portrait and landscape. The hills_herds measurement walks between the goat and Curlyling barns. Compare the same eight birds, four dairy animals and four wool animals in both builds. The pre-feature sandbox stripped these actors from Hills, so the benchmark uses its own full human fixture to supply the missing actors in memory after validating the original setup. This increases the reference workload to match the candidate. No fixture is saved. The existing per-frame limits and paired regression threshold still apply.

## 4. Instalator Windows

Zadanie `windows-installer` uruchamia się po zielonych testach gry. Buduje instalator Windows x64 z tej samej wersji Godot, sprawdza zapisy na Windows oraz testuje instalację, uruchomienie, ponowną instalację i odinstalowanie. W artefakcie `GreenhillFarm-Windows-x64` znajduje się plik Setup i jego suma SHA-256. Instalator działa na koncie użytkownika, a zapisy w `%APPDATA%\Godot\app_userdata\Farming Game` zostają po odinstalowaniu. Wersja przeglądarkowa korzysta z osobnych zapisów.
