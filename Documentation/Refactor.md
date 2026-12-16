# Refaktoryzacja — etap 1
Punkt odniesienia: Alpha 0.37.0, e483af9.
- Farm.gd zachowuje stan, pola zapisu, publiczne metody i współpracę z istniejącymi modułami.
- UI/MenuActions.gd przejmuje dyspozytor menu z zachowaniem identyfikatorów, kolejności warunków, operacji i zapisów. Szybka ścieżka młyna pozostaje w Farm.gd.
- Systems/FarmInteractions.gd przejmuje wybór celu, użycie obiektów i głaskanie. Bez zmiany priorytetów, promieni, blokad i kolizji.
- check_modular_actions w full_farm sprawdza oba profile, zwykłe i pełne farmy, wybór celu, otwieranie menu, ilość, zamykanie oraz blokadę młyna. Dotychczasowe testy menu, sadownictwa, handlu, zapisów i 336 dni nadal obowiązują.
- release_performance zachowuje wszystkie pomiary i progi. Dodatkowa asercja sprawdza delegowanie celu księgi sadu.
- Bez zmian mechanik, schematu zapisu, grafiki i ekonomii. Następne etapy mogą wydzielić zmianę dnia, sesję i renderer; nie należy łączyć ich z tym etapem przed zielonym CI.
