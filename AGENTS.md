# Greenhill Farm — zasady rozwoju i publikacji

Obowiązują w całym repozytorium, również w kolejnych sesjach.

Kierunek graficzny całej gry to [Cozy Low Poly × Stylized Fantasy](Documentation/ArtDirection.md). Stosuj go przy projektowaniu nowych modeli, materiałów i regionów.

## Każda zmiana mechaniki

1. Każda nowa lub zmieniona mechanika musi przejść testy poprawności i wydajności przed publikacją. Dodaj do wykonywanego zestawu przypadek typowy, graniczny i test niedozwolonej akcji. Potwierdź zachowanie na zwykłej i w pełni rozbudowanej farmie. Jeżeli funkcja wymaga odblokowania, sprawdź też wcześniejszą blokadę.
2. Każdej naprawie błędu musi towarzyszyć test regresji. Najpierw odtwórz problem, potem sprawdź poprawkę. Obejmij wszystkie powiązane gatunki, narzędzia lub menu.
3. Dla każdej mechaniki dodaj lub rozszerz odpowiedni pomiar w `Tests/release_performance.gd`. Mierz rzeczywistą pracę, potwierdź wynik akcji i udokumentuj scenariusz. Dla nowej metryki dodaj budżet w `Tools/release_gate.py`. Oba projekty muszą wykonać porównywalną operację. Dla zupełnie nowej funkcji porównuj koszt całego scenariusza z wcześniejszym zachowaniem i osobno sprawdź nową funkcję.
4. Chroń stare zapisy, kopie zapasowe i oddzielne zapisy sandboxa. Zmiany danych wymagają migracji, testu odczytu starej wersji i ponownego zapisu. Testy korzystają z odrębnych plików. Nie używaj zapisów graczy.
5. Przy zmianach wizualnych sprawdź sterowanie i widok na telefonie oraz komputerze. Zachowaj jakość obrazu, chyba że użytkownik uzgodni zmianę. Mierz płynność i pamięć na urządzeniu, gdy są dostępne. Zgłoś brak weryfikacji.
6. W opisie zmiany połącz każdą mechanikę z nazwą testu, pomiarem, wynikiem i ewentualnym ryzykiem. Sprawdź merytorycznie pokrycie. CI wykrywa zmiany plików, ale nie rozpoznaje intencji kodu.

## Publikacja

- Synchronizuj z GitHubem i zachowuj równoległe zmiany. Wysyłaj kompletne zmiany projektu na GitHub. Nie umieszczaj sekretów, lokalnych zapisów ani wygenerowanych plików roboczych.
- Uruchom testy opisane w [procedurze wydania](Documentation/ReleaseChecks.md). Publikuj obie wersje wyłącznie po zielonym przebiegu GitHub Actions na main. Sprawdź identyfikatory wersji na obu stronach.
- Nie wyłączaj, nie pomijaj ani nie osłabiaj testów, progów lub ochrony zapisów dla uzyskania publikacji. Nie zastępuj nieudanego pomiaru zerem. Wyjaśnij regresję i napraw przyczynę. Zmiany metodologii wymagają odrębnego uzasadnienia i porównania.
- Jeżeli kontrola zawiedzie, poprzednie wydanie pozostaje dostępne. Podaj użytkownikowi wynik i link do przebiegu. Nie ogłaszaj wdrożenia na podstawie samego wysłania kodu.
