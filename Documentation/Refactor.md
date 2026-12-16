# Refaktoryzacja — etap 1
Punkt odniesienia: Alpha 0.37.0, e483af9.
- Farm.gd zachowuje stan, pola zapisu, publiczne metody i współpracę z istniejącymi modułami.
- UI/MenuActions.gd przejmuje dyspozytor menu z zachowaniem identyfikatorów, kolejności warunków, operacji i zapisów. Szybka ścieżka młyna pozostaje w Farm.gd.
- Systems/FarmInteractions.gd przejmuje wybór celu, użycie obiektów i głaskanie. Bez zmiany priorytetów, promieni, blokad i kolizji.
- check_modular_actions w full_farm sprawdza oba profile, zwykłe i pełne farmy, wybór celu, otwieranie menu, ilość, zamykanie oraz blokadę młyna. Dotychczasowe testy menu, sadownictwa, handlu, zapisów i 336 dni nadal obowiązują.
- release_performance zachowuje wszystkie pomiary i progi. Dodatkowa asercja sprawdza delegowanie celu księgi sadu.
- Bez zmian mechanik, schematu zapisu, grafiki i ekonomii. Następne etapy mogą wydzielić zmianę dnia, sesję i renderer; nie należy łączyć ich z tym etapem przed zielonym CI.

## Etap 2 — DayCycle
- Przygotowany na osobnej gałęzi zależnej od etapu 1, aby nie anulować jego CI. Nie publikować przed zaliczeniem obu etapów.
- Systems/DayCycle.gd przejmuje pełną sekwencję następnego dnia, zachowując kolejność operacji, wywołania losowe, blokady, zapis przed i po zmianie oraz publiczne Farm.next_day(). Stan trwały pozostaje w Farm.gd; brak migracji.
- check_day_cycle_guards sprawdza blokadę podczas jazdy, powitania, oczekiwania na kupca i aktywnej pracy; porównuje migawkę stanu. Dotychczasowy audyt 336 dni i family_dawn mierzą faktyczne przejście. Dodano sprawdzenie końca fazy produkcji i porannego zegara po family_dawn (bez zmian limitów). Walidacja zapisów pozostaje w funkcjonalnym audycie rzeczywistych danych gospodarstwa.

## Etap 3 — FarmSession
- Etapy 1 i 2: pełne CI 297/298 zaliczone, w tym porównanie wydajności i Chromium.
- Systems/FarmSession.gd przejmuje ścieżki zapisów, preferencje, profil, wybór gospodarstwa, inicjalizację wyboru, nową grę i kontynuację. Farm zachowuje stan, publiczne metody i konfigurację sceny. Brak zmian schematu, nazw plików i danych startowych.
- check_session_guards w full_farm sprawdza oba profile i tryby, izolację ścieżek, blokady zmiany gospodarstwa, powtórny wybór aktywnego gospodarstwa i ochronę przed resetem bez potwierdzenia. Dotychczasowe testy odczytu, uszkodzonego celu, kopii, przełączania i Chromium pozostają obowiązkowe. Benchmark zachowuje ścieżkę izolowanego pliku i profil.

## Etap 4 — FarmAudio
- Systems/FarmAudio.gd przejmuje generowanie dźwięków, inicjalizację i zwalnianie odtwarzaczy, głośność, odtwarzanie i poranny śpiew koguta. Stan i publiczne API pozostają w Farm, wczesne blokady dźwięku pozostają w gorącej ścieżce Farm.play_* (wywoływanej przez renderer dla każdego zwierzęcia). Nie zmieniono próbek, kolejności RNG, głośności, dystansu ani czasu przerw.
- check_audio w full_farm sprawdza długość, format, deterministyczność, poziom szczytowy i brak wpływu na zapis. Benchmark zachowuje identyczny tryb headless i wszystkie dotychczasowe progi; odsłuch na fizycznym urządzeniu pozostaje do wykonania. Osobna gałąź pozwala dokończyć CI etapu 3.

### Weryfikacja etapu 4
- CI 299: funkcjonalne i zapisy zaliczone, porównanie market_human niezaliczone (mediana ilorazów ok. 1.1014 przy limicie 1.10). Nie ustalono jednoznacznej przyczyny; nie zmieniamy progu ani scenariusza.
- Optymalizacja: w renderowaniu krów i owiec odczyt stałych dla aktualizacji stada raz na klatkę zamiast dla każdego zwierzęcia; usunięto powtórne is_called dla owiec; w animacji wspólnej cache zegara i profilu na czas wywołania. Blokada niedostępnego odtwarzacza następuje przed obliczaniem fazy dnia, bez zmiany warunków odtwarzania i RNG. Testy market_human/market_hills sprawdzają również kompletność modeli. Etap krajobrazu odłożony do zaliczenia bramki wydajności.

## Etap 5B — FarmLandscape
- CI 300: wszystkie testy funkcjonalne i porównanie wydajności zaliczone; eksport Web zaliczony, Chromium w toku w chwili przygotowania etapu.
- Art/FarmLandscape.gd przejmuje deterministyczne generowanie terenu, ścieżek, kwiatów, drzew i stawu. Zachowano geometrię, tekstury, kolejność RNG, współdzielone materiały, nazwy węzłów i rejestrację kolizji. FarmWorld3D pozostaje właścicielem sceny i list animacji, a jego dotychczasowe API deleguje do modułu.
- Test ścieżki porównuje tablice siatki, UV i materiały wywołań fasady oraz modułu. Dotychczasowy check_landscape obejmuje oba profile, sezony, wysokość terenu, sad i staw. Benchmark zachowuje wszystkie pomiary i dodaje asercję kolizji stawu oraz obecności ścieżek.

## Etap 5C — FarmBuildings i ConstructionVisuals
- Etap 5B: funkcjonalne i zapisy zaliczone, porównanie wydajności w toku w chwili przygotowania. Osobna gałąź bez anulowania poprzedniego CI.
- Art/FarmBuildings.gd przejmuje domy zewnętrzne, piwnicę, księgi, zagrody, kurnik, karmidła, oborę, owczarnię, warsztat stolarza i przebudowy. Art/ConstructionVisuals.gd przejmuje pozycje budów, geometrię placów oraz modele budowniczych. Animacja ekip i stan zadań pozostają w obecnych skryptach. Zachowano nazwy węzłów, kolejność wywołań, współdzielone materiały, rejestrację kolizji i publiczne API. Nie zmieniano kosztów, poziomów, harmonogramu ani danych zapisu.
- check_building_modules sprawdza istniejące budynki i obie wersje gospodarstwa, pozycje budowy, rig dwóch budowniczych i brak nowych kolizji placu. Benchmark pełnej farmy sprawdza obecność budynków bez zmiany mierzonego scenariusza lub progów.

## Etap 5D — LivestockModels
- CI 300–302: dźwięk/optimizacja, krajobraz, budynki i konstrukcje zaliczyły pełne testy, wydajność i Chromium.
- Art/LivestockModels.gd przejmuje sześć fabryk modeli drobiu i ssaków, w tym delegowanie do HillsStock i Mangalitsa. Geometria, identyfikacja Ani, materiały i struktury rigów bez zmian. FarmWorld3D zachowuje stan, publiczne API i wszystkie pętle animacji. Wydzielenie animacji to osobny etap po CI.
- Testy sprawdzają rigi, rozmiar młodych ptaków, brak zmian list i zapisu po utworzeniu modeli; benchmark sprawdza kompletność drobiu i pozostałych stad. Nie zmieniono progów ani mierzonych scenariuszy.

## Etap 5E — nawigacja i animacje zwierząt
- Art/AnimalNavigation.gd: siatki AStar, cache, wybór celu, ścieżki i przywoływanie. Art/BirdBehavior.gd: pozy, zachowanie, opieka nad drobiem. Art/HerdAnimation.gd: świnie, krowy, owce i wspólne animacje chodu. FarmWorld3D pozostaje właścicielem sceny, RNG, cache, stanu animacji i list modeli, zachowuje fasady. Połączenia wewnątrz modułów są bezpośrednie, aby ograniczyć narzut w gorących pętlach. Bez zmiany parametrów zachowań, RNG, blokad, odległości, kolejności aktualizacji i mechanik.
- Nowe testy: zgodność siatek i przeszkód, ponowne użycie cache, stan ptaka, reset pozy, fasada chodu, niezmienność migawki. Benchmark sprawdza istniejący cache przed trasą handlową; nie zmienia pomiarów ani limitów. Etap na osobnej gałęzi, poprzedni CI w toku.

## Etap 5F — WorldLighting i FarmCamera
- Art/WorldLighting.gd przejmuje konfigurację światła i środowiska, zmianę palet sezonowych, śnieg, pogodę, świt i zmierzch. Art/FarmCamera.gd przejmuje konfigurację kamery, śledzenie, płynne przejścia, zoom i projekcje. Kolejność tworzenia węzłów, stan, zasoby, palety, stałe, publiczne API i obliczenia bez zmian. FarmWorld3D pozostaje właścicielem sceny. Brak zmian mechanik i formatu zapisu.
- check_camera_module sprawdza cztery tryby kamery, normalizację sterowania, projekcję na równym terenie i przywrócenie stanu. Istniejące testy świtu, sezonów, wnętrz i wzniesień nadal obowiązują. Benchmark ridge_dawn sprawdza poprawność kamery i światła bez zmiany mierzonego scenariusza lub progów. Fizyczny telefon nadal wymaga weryfikacji. Poprzedni CI animacji w toku; osobna gałąź.

## Stabilizacja — typowany stan renderera
- CI 303 (modele) zaliczone; CI 304–305 (animacje/kamera) funkcjonalne i zapisy zaliczone, bramka wydajności niezaliczona. Nie publikować. W CI 305 największe regresje: normal_milling, normal_walk, full_walk, menu_navigation. Nie ustalono jednoznacznej przyczyny. Hipoteza: dynamiczny dostęp do właściwości Node3D w wydzielonych gorących pętlach.
- WorldFrameState.gd to baza FarmWorld3D z dotychczasowymi polami i stałymi używanymi przez nawigację, animacje, kamerę i oświetlenie. Moduły otrzymują typowany obiekt zamiast ogólnego Node3D. Jeden właściciel danych, bez kopii, bez zmian algorytmów, kolejności lub częstotliwości aktualizacji. Rzadkie wywołania fabryk i dekoracji nadal przez dotychczasowe API. Test potwierdza wspólną bazę; dotychczasowe scenariusze i progi pozostają niezmienione. Wynik wymaga CI; pomiar CPU nie zastępuje testu GPU na telefonie.

## Stabilizacja — integralność zapisu sadu
- Wersja schematu 25 wymaga obecności obu pól orchard_level i orchard_plants. Brak jednego pola odrzucany również w starych schematach; oba brakujące są migrowane tylko w schematach do 24. Walidacja wartości i izolacja map pozostają bez zmian. Nie zmieniono algorytmu rotacji kopii, identyfikatorów przedmiotów ani rozgrywki.
- Schemat 24 obejmował zarówno wersję sprzed sadu, jak i pierwsze wydanie sadownictwa. Jeżeli w takim zapisie brakuje obu pól, bez dodatkowych informacji nie można odróżnić starego zapisu od uszkodzenia; zachowujemy zgodność wstecz. Nowy schemat usuwa tę niejednoznaczność dla kolejnych zapisów.
- check_orchard_save_schema: poprawny schemat 24 z sadem, stary bez sadu, uszkodzony częściowy schemat 24, brak jednego lub obu pól schematu 25, odzyskanie kopii bez zmiany jej bajtów i zapis po odzyskaniu. Dotychczasowy rzeczywisty zapis Alpha 0.22.9 i testy DLC nadal obowiązują. Benchmark nadal mierzy rzeczywiste zapisy i potwierdza komplet pól poza pomiarem. Osobna gałąź, pełna weryfikacja wymagana.

## Stabilizacja — powrót gorących pętli do renderera
- CI 307 nadal nie spełniało limitów wydajności mimo typowania stanu; CI 308 zatrzymało się na asercji testu domu, która oczekiwała schematu 24. Ostatni pełny zielony przebieg to CI 303 (edc41556), obejmujący modele zwierząt. Na jego bazie zbudowano kandydata z dotychczasową poprawką schematu 25. Wycofano tylko etapy 5E, 5F i typowany stan (pozostają na osobnych gałęziach). Wszystkie wcześniejsze moduły, grafika, mechaniki i optymalizacje pozostają. FarmWorld3D wraca do 2561 linii. Nie ma pewności, który konkretny odczyt/wywołanie powodowało regresję; diagnostyka jest oddzielna.
- Zachowano testy funkcjonalne nawigacji, póz, chodu, czterech kamer, geometrii i integralności zapisu, zastępując asercje nieistniejących fasad testami zachowania. Test domu sprawdza aktualny schemat 25 oraz faktyczną migrację z 23. Wszystkie limity bramki wydajności niezmienione; publikacja dopiero po zaliczeniu.
