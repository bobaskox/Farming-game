# Greenhill Farm — punkt odniesienia i plan migracji

Stan z 10 grudnia 2026. Bazą jest f70ea46 (Alpha 0.22.9, schemat zapisu 21). Wcześniejsze commity 9fbc8ca oraz 9c7241b dotyczą cen sezonowych i piwnicy. Aktywna gra uruchamia Farm.tscn w Godot 4.4.1. Główny index.html prowadzi do eksportu Web. Katalog UnityProject jest historyczny.

## Audyt kodu aktywnego projektu

| Obszar | Stan wyjściowy i konsekwencje dla migracji |
| --- | --- |
| Scena i stan | Jedna scena Node2D. Farm.gd ma 3480 wierszy i 253 metody. Inicjalizuje grządki, stada, dźwięk, okna i świat. Przeprowadza świt i rozliczenia w określonej kolejności. Zachować interfejs wywołań używany przez testy i scenę. |
| Interfejs i wejście | Farm rysuje ręcznie menu z numerami akcji i aktualizuje ich obszary dotykowe. Obsługuje dwa identyfikatory dotyku, joystick, USE, klawiaturę, orientację ekranu i kamerę. Plecak ma trzy ręczne równoległe listy. Zastąpić ich źródło bez zmiany kolejności i metryk kontrolek. |
| Świat i animacja | FarmWorld3D ma 3107 wierszy i 105 metod. Buduje proceduralnie farmę, modele, oświetlenie i stada. Współdzieli siatki i tekstury pomiędzy przebudowami. AStarGrid2D obsługuje ruch zwierząt. Budowniczowie mają własne animacje i trasy. Animacja karmienia potwierdza faktyczne wykonanie opieki, a sprzedaż potrafi usuwać węzły po indeksie. Wydzielenie widoku musi zachować te momenty i stabilne ID zwierząt. |
| Kolizje i obciążenie | Ruch jest dzielony na podkroki, can_step sprawdza listę przeszkód z odrzucaniem po prostokącie. Test porównuje wynik z pełnym sprawdzeniem dla 600 ruchów. update_trade_displays buduje zestawienia przesyłek w cyklu aktualizacji. Skala kosztu zależy od liczby aktywnych obiektów. Pomiar headless nie określa FPS urządzenia. |
| Uprawy i kalendarz | CropCatalog opisuje osiem upraw. CropSystem stosuje podlewanie, nawóz, ponowne zbiory i grządki dwupolowe. SeasonSystem i WeatherSystem to czyste reguły. Obecny walidator wiąże pozycje i liczbę grządek z mapą bazową. Wieloletnie nasadzenia wymagają niezależnego cyklu życia i miejsca. |
| Hodowla | AnimalSystem korzysta ze stanu Farm, LivestockRules współdzieli reguły ssaków. Drób ma osobne zbiory rekordów, wieku, jaj i identyfikatorów kwok. Stan oczekujących narodzin rezerwuje miejsca. Walidator częściowo powtarza parametry gatunków. |
| Przechowywanie | InventorySystem oblicza miejsca według stosów po 20. Plecak ma 12/24/36/48 miejsc, spiżarnia 0/100/250/500 sztuk, wspólna piwnica 200 sztuk. Skrzynia filtruje osiem surowców. Farma przechowuje dziesiątki osobnych pól i tablice jakości jaj. Kontrolować pojemność przed zmianą obu stron transferu. |
| Handel | TradeSystem i menu używają liczbowych indeksów oraz osobnych liczników zamówień, dostaw i przesyłek. Istnieją starsze stawki refundacji i poprzednie ceny przesyłek. Oczekujący handlarz blokuje modyfikację oferty. Zachować dzień wyceny, obsługę starych cen i jednokrotne rozliczenie. |
| Budowa, praca i młyn | ConstructionSystem ma 13 rodzajów operacji i blokadę wspólnego placu. Stan zleceń zawiera dzień rozpoczęcia oraz pozostałe dni. InventorySystem zużywa pszenicę w chwili zlecenia, przechowuje kolejkę i odrębne wyjścia młyna. Nie pobierać składników ponownie po wczytaniu. |
| Zapis | SaveSystem pobiera pola przez SAVE_FIELDS, waliduje i dopiero potem odtwarza stan. Format store_var bez obiektów, limit odczytu 2 MB, tymczasowy zapis odczytywany przed rotacją kopii .bak. Odczyt odróżnia stary układ 12 grządek oraz uzupełnianie pól kolejnych schematów. Nowy format musi chronić również poprawny plik z niedostępnym pakietem. |
| Grafika, pamięć i publikacja | GL Compatibility, eksport jednowątkowy. Aktualizacja świata i UI jest wykonywana co klatkę, część kolorów, materiałów i geometrii jest buforowana. Stary świat jest odpinany i zwalniany po klatce. GitHub Actions wykonuje import, start, regresję, eksport, Chromium 420 × 800 i wdrożenie Pages. Sam test otwarcia w rozmiarze telefonu używa klawiatury. |

## Wyniki bazowe

Ostatni push na main miał zielony workflow. Lokalny test na oficjalnym Godot 4.4.1 uzyskał POULTRY_STAGE_1_TEST: PASS. Symulacja 360 dni zebrała i rozliczyła 210 marchwi, 168 pszenicy, 126 ziemniaków, 24 kapusty, 90 ogórków, 144 truskawki, 75 pomidorów i 24 dynie. Zimowa produkcja wyniosła 270 mleka i 90 wełny. Przy czterech przebudowach tej samej sceny liczba węzłów przed i po wyniosła 2495. Po sprzątnięciu scen testowych licznik osieroconych węzłów wyniósł zero. To obserwacje konkretnego scenariusza.

W repozytorium i historii nazw plików nie znaleziono zapisów graczy. Istnieją syntetyczne scenariusze starych formatów. Należy dodatkowo przenieść zapis wygenerowany przez rzeczywisty kod 0.22.9 do nowego wydania. Pomiar pamięci GPU, FPS urządzenia fizycznego i obciążenia większych gospodarstw wymaga osobnego badania.

## Kolejność zmian i kryteria odbioru

1. Utrwalić stan bazowy i udostępnić istniejący test poza skryptem YAML, aby ten sam plik działał lokalnie i w CI. Oddzielić testowanie gałęzi technicznej od wdrożenia Pages.
2. Zbudować katalog przedmiotów z utrwalonymi identyfikatorami, przypisaniem do pakietu, cenami i regułami magazynów. Podłączyć faktyczny plecak i sprawdzić kolejność, kompletność i błędne odwołania.
3. Scalić stany magazynowe i transfery. Stary schemat rozpakować jednokrotnie, sprawdzając zachowanie ilości, jakości jaj i stanu wszystkich magazynów. Testować również pełny plecak oraz błędne dane i odzyskiwanie kopii.
4. Przełączyć handel na katalog, z zapamiętywaniem ceny i zachowaniem starszych rozliczeń. Sprawdzić anulowanie części zamówienia i ponowną próbę odbioru.
5. Oddzielić parametry cykli roślin i gatunków od mechanizmów. Testować roślinę wieloletnią i nowy gatunek jedynie w testach.
6. Zastąpić powtarzające się tabele budynków definicjami poziomów, kosztów, warunków oraz miejsc. Sprawdzić wszystkie istniejące ulepszenia.
7. Podłączyć obie receptury młyna do wykonywalnego systemu produkcji, a budowy do rezerwacji zadań. Przetestować zachowanie rozpoczętej pracy po restauracji.
8. Wydzielić odpowiedzialności scen i interfejsu. Porównać render, ruch, obszary dotyku i animacje w działającym eksporcie.
9. Zarejestrować bazową mapę i gospodarstwo halflingów. Przetestować kolejność zależności pakietów, własność i odmowę nadpisania pliku bez wymaganej zawartości.
10. Powtórzyć całą regresję, migracje, próby rozszerzalności i obciążenia. Po pomyślnym wdrożeniu sprawdzić publiczny adres oraz wersję. Kolejne etapy aktualizują ten dokument o wykonane zmiany.

## Odtworzenie testów

Użyć wersji silnika z workflow i uruchamiać polecenia w katalogu repozytorium.

```sh
godot --headless --path GodotProject --editor --import
godot --headless --path GodotProject --quit-after 10
godot --headless --path GodotProject --script "$PWD/Tests/farm_regression.gd"
```

Wymagany jest komunikat PASS i brak błędów skryptu. Testy znajdują się poza GodotProject, więc scenariusze testowe nie wchodzą do eksportu gry.

## 0.23.1 — katalog i plecak

Content/Halfling/Items.gd opisuje przedmioty w kolejności dotychczasowego widoku plecaka. Istniejące narzędzia mają magazyn equipment. Nasiona i plony pobierają ceny z CropCatalog. Core/ItemRegistry.gd rejestruje całą partię dopiero po walidacji. Publiczne ID ma postać pakiet:klucz. Dotychczasowe klucze bazowe pozostają aliasami magazynowymi. UI pobiera nazwę z tr(), ikonę i jakość jaja z rekordu. Dodawanie pozycji do okna plecaka wymaga definicji z magazynem bag. Testy izolowanego rejestru znajdują się w Tests/architecture.gd.

## 0.23.2 — magazyny i migracja

ItemStorage utrzymuje ilości według lokalizacji oraz klucza katalogowego. Transfer sprawdza kategorię, limit sztuk lub stosów i dostępne źródło przed zmianą obu stron. Otwarte interfejsy farmy używają mapy aliasów starych nazw. Tablice czterech jakości jaj zachowują semantykę istniejących wywołań. Zamknięta przesyłka rezerwuje fizyczną ilość w osobnym magazynie. W pliku schematu 22 towar zapisuje się raz, pod pełnym ID i magazynem. Płaski snapshot jest widokiem zgodności dla starych migracji i testów.

Plik Tests/fixtures/alpha-0.22.9.save został wygenerowany silnikiem Godot 4.4.1 na niezmienionym commicie f70ea46. Zawiera budowę kurnika, dwie partie mielenia, jaja klasy drugiej (indeks 2), zapasy w piwnicy oraz nieodebraną paszę. Test porównuje cały stan po migracji, zapisaniu go na dysk i ponownym wczytaniu. To zapis scenariusza kontrolowanego, nie prywatny plik gracza.

## 0.23.3 — handel (część 1)

Wycena przedmiotów zamawianych i wysyłanych korzysta z ItemRegistry, z zachowaniem starszych stawek i wyceny na dzień wysłania. Dostawy i zwroty przesyłek korzystają z ItemStorage.transfer; rozliczenie czyści wszystkie zarejestrowane pozycje przesyłki, również jakości jaj. Kolejność odbioru dostaw pozostaje zgodna z wersją bazową. Stabilne indeksy menu oraz zamówienia żywych zwierząt nie zostały zmienione. Test architektury obejmuje ceny bazowe, częściowy zwrot, izolowany przedmiot, zmianę sezonu i blokadę wysyłki. Pozostaje przepięcie pozostałych akcji i etykiet UI na wspólne metody, przegląd migracji i weryfikacja CI; etap 4 nie jest jeszcze zamknięty.

## 0.23.4 — handel (część 2)

Wszystkie dotychczasowe akcje kupowania przedmiotów i pakowania produktów, również jaj o różnych jakościach, używają wspólnych operacji. Ceny i etykiety menu nasion, zaopatrzenia i wysyłek są odczytywane z katalogu, a kolejność i identyfikatory przycisków pozostają zgodne z wersją bazową. Zwroty zamówień przedmiotów modyfikują magazyn zamówień; zamówienia żywych zwierząt zachowują niezależne reguły rezerwacji i ceny. Podsumowanie przesyłki uwzględnia wszystkie zarejestrowane produkty. Testy obejmują zmianę ceny katalogowej w izolowanym scenariuszu, częściowy zwrot, wielokrotny odbiór dostawy i pakowanie jaj. Nie zmieniono schematu 22 ani wartości balansu. Ceny rozpoczętych transakcji korzystają z zachowanego dnia/okresu wyceny i reguł zgodności ze starszymi zapisami; nie wprowadzono jeszcze zmiennych cen regionów. Nowe pakiety z własnymi pozycjami menu i handlem regionalnym wymagają dalszej integracji w etapie zawartości/map. Etap 4 wymaga zielonego CI przed rozpoczęciem etapu 5.

## 0.23.5 — definicje roślin i zwierząt (etap 5)

Dane ośmiu istniejących upraw przeniesiono do Content/Halfling/Crops.gd; dotychczasowe API CropCatalog i identyfikatory zapisów pozostają stabilne. PlantLifecycle oddziela wzrost i regrowth upraw jednorocznych od kodu Farm, oraz zawiera wykonywalne, niezależne reguły roślin wieloletnich (wzrost młodej rośliny, spoczynek, owocowanie, ciągłe sezony, limit roczny i bezpieczny zbiór). Nie ma jeszcze sadzenia drzew, nowych przedmiotów ani sadu w grze. Testowa roślina istnieje tylko w Tests. Dokładne dostawy, nawożenie i integracja miejsca sadu pozostają przyszłą aktualizacją.

Content/Halfling/Animals.gd skupia parametry ssaków i drobiu. LivestockRules zachowuje dotychczasowy interfejs SPECIES, ale wspólne reguły dojrzewania, paszy i rozkładu urodzeń działają na przekazanej definicji, również testowego gatunku. AnimalSystem i wybrane limity walidacji zapisów korzystają z tych danych; zachowano odrębne zachowania drobiu, świń, krów i owiec oraz zgodność starszych rezerwacji miotów. Nie zmieniono schematu 22 ani wartości balansu. Dodanie pełnoprawnego nowego gatunku wymaga nadal integracji jego modelu, zagrody, handlu, zapisów i zachowania w świecie; rejestracja pakietów jest etapem 9. Testy obejmują walidację definicji, cykl wieloletni, blokadę podwójnego zbioru, zimowanie, roczny reset oraz testowego ssaka bez zmiany zawartości gry.

## 0.23.6 — budynki i rozbudowy (etap 6)

Content/Halfling/Buildings.gd definiuje 13 dotychczasowych operacji, ich stabilne identyfikatory, aliasy liczbowe, ceny, dni, wymagania, pole stanu, poziom początkowy i wspólny plac budowy. BuildingRules wycenia operację na podstawie definicji i stanu (także słownika ze starego zapisu). ConstructionSystem używa tej samej definicji do wyceny, rezerwacji placu i zakończenia budowy; SaveSystem używa wspólnej reguły do sprawdzenia istniejących zleceń. Zachowano dawny limit pięciu dni w zapisie, aby nie zmieniać zgodności wstecznej. Menu budowy korzysta z istniejących identyfikatorów przycisków zapisanych w definicjach. Dwie ekipy, moment pobrania złota, początek pracy następnego dnia, działanie budynku podczas rozbudowy, grafika i trasy krasnoludów pozostają bez zmian. Test architektury niezależnie porównuje wszystkie 27 dotychczasowe wyceny (poziomów operacji), wymagania, zakończenie, zapis zlecenia i maksymalne poziomy. Warsztat testowy jest wyłącznie słownikiem w testach. Współrzędne modeli i tras nadal należą do widoku FarmWorld3D, a rejestr pakietów oraz trwałe identyfikatory nowych typów zleceń wymagają etapów 7–9. Nie dodano nowych budynków ani nie zmieniono schematu 22. Przed etapem 7 wymagany jest zielony CI.

## 0.23.7 — receptury produkcji i rezerwacja pracy (etap 7)

Content/Halfling/Recipes.gd definiuje obie dotychczasowe receptury żaren, czas partii, identyfikatory oraz wejścia i wyjścia. ProductionRules weryfikuje dane i rezerwuje komplet składników przed rozpoczęciem produkcji; komplet wyników trafia do magazynu stacji. ProductionSystem obsługuje aktywne zlecenie, FIFO, zegar, zakończenie przed snem i odbiór produktów. InventorySystem zachowuje zgodny interfejs. Schemat 22 nadal zawiera te same aliasy mill_kind, mill_pending, mill_seconds i mill_queue; odtworzone zlecenia nie pobierają pszenicy ponownie. Czas pozostaje 3 + 0,5 s za sztukę, proporcje 1:2 paszy i 1:1 mąki, limit 20 oczekujących zleceń. Wyjściem obsługiwanym przez bieżące reguły jest magazyn mill; przyszłe ograniczone magazyny wymagają wspólnej rezerwacji miejsca dla wszystkich produktów.

TaskRules obsługuje limit równoległych rezerwacji, unikalny cel pracy i upływ pełnych dni. Budowniczowie i walidacja ich zapisów używają tych samych rezerwacji pochodzących z istniejących zleceń; nie ma drugiej kopii stanu pracowników. Testy obejmują rezerwacje celu, limit ekip, czas pracy, dokończenie rzeczywistych zleceń z pliku 0.22.9 bez ponownej opłaty, powtórne zakończenie oraz atomową rezerwację wielu składników. Nie dodano jeszcze zatrudniania halflingów, stawek wynagrodzeń, dodatkowych budynków ani receptur dostępnych graczowi; potrzebują integracji z konkretnymi zadaniami, trasami, UI i pakietami. Przed etapem 8 wymagane jest zielone CI.

## 0.23.8 — wydzielenie widoku i wejścia (etap 8)

UI/FarmMenus.gd zawiera renderowanie okien, plecaka, przycisków, ikon i paginacji; UI/FarmHud.gd rysuje HUD, efekty i opisy obiektów; UI/FarmInput.gd obsługuje dotyk, mysz oraz klawiaturę. Wywołania rysowania pozostają na tym samym CanvasItem Farm (w tej samej kolejności), a metody Farm są zgodnymi delegatami, aby zachować istniejące wywołania scen i testów. Wspólny FarmLayout opisuje geometrię przycisków i pasek narzędzi. GroundMotion wydziela geometrię kolizji i ruch z FarmWorld3D; ten ostatni nadal odpowiada za modele 3D, kamerę, animacje i przekazywanie zdarzeń pracy. Nie zmieniono układu UI, sterowania, balansu ani zapisu. Testy obejmują geometrię dla trzech proporcji ekranu, ścianę, wyjście z przeszkody, podkroki i dostawę; istniejąca regresja obejmuje obszary dotyku, kamery, animacje, kolizje i zwalnianie scen. Wywołania modułów UI nadal korzystają z odczytu stanu Farm i jego publicznych metod, nie są całkowicie niezależnym modelem prezentacji; pełna weryfikacja wyglądu i dotyku na telefonie fizycznym nie jest możliwa w CI. Przed etapem 9 wymagany jest zielony CI oraz test eksportu Chromium.

## 0.23.9 — rejestr pakietów, ras i map (etap 9)

ContentRegistry rozdziela zainstalowane manifesty od uprawnień użytkownika. Rejestracja partii jest atomowa, porządkuje zależności i odrzuca brakujące zależności, duplikaty oraz cykle. Pakiet Halfling rejestruje faktyczne przedmioty i bazową mapę Greenhill; GreenhillMap utrwala granice, pozycję startową i 24 indeksy grządek. Nie dodano żadnej nowej grywalnej rasy ani mapy, sklepu DLC ani weryfikacji zakupów; przyszła integracja platformowa musi dostarczać uprawnienia niezależnie od pliku zapisu. W bieżącej wersji tylko mapę i rasę bazową można uruchomić.

Schemat 23 dodaje metadane mapy, rasy i wymaganych pakietów (z wersjami minimalnymi i zależnościami) do koperty dotychczasowego stanu. Schematy 1–22 są nadal odczytywane. Brak wymaganego pakietu, uprawnienia, przedmiotu lub obsługi mapy oraz rozpoznany nowszy format blokują odczyt przez zastępczą kopię i zapis na tę samą ścieżkę, zarówno przy problemie z plikiem głównym, jak i kopią .bak. To celowo zachowawcza decyzja: nie usuwamy danych za użytkownika. Menu nie pozwala zastąpić chronionego zapisu nową grą. Uszkodzone pliki bez rozpoznawalnego stanu nadal korzystają z wcześniejszego mechanizmu odzyskiwania. Ochrona dotyczy tej wersji i przyszłych wersji używających reguł; wcześniejsze wydania nie mają tej ochrony. Testy obejmują rejestrację zależności, uprawnienia, cykle, kolejność grządek, migrację schematu 22, zapis z izolowanym pakietem i odmowę nadpisania dwóch kopii. Etap 10 obejmuje pełny audyt i wdrożenie po zielonym CI.

## 0.24.0 — audyt końcowy (etap 10)

Weryfikacja gałęzi technicznej 0.23.9 (run 48646219118, commit c8bb51f) zakończyła się sukcesem: import, uruchomienie, obie regresje, eksport Web i Chromium (nowa gra, ponowne wczytanie). Porównanie do bazowego f70ea46 potwierdziło 10 commitów do przodu, bez rozbieżności main. Symulacja 360 dni: 210 marchwi, 168 pszenicy, 126 ziemniaków, 24 kapusty, 90 ogórków, 144 truskawki, 75 pomidorów i 24 dynie; każda sztuka rozliczona. Zimą 270 mleka i 90 wełny. Cztery przebudowy świata: 2495/2495 węzłów, 0 osieroconych po sprzątaniu. To scenariusz kontrolowany z wyłączonymi losowymi chorobami (osobne testy chorób pozostają).

Audyt kodu wykazał potrzebę sprawdzania typu magazynu przed iteracją po jego zawartości oraz kompletności zależności zadeklarowanego pakietu. Dodano te zabezpieczenia, odrzucanie niepoprawnego typu schematu, test odzyskania poprawnej kopii przy uszkodzeniu magazynu, test ochrony nowszego pliku .bak wraz z głównym plikiem i blokadę startu nowej sesji. Testy wejścia przechodzą przez _input, sprawdzając dotknięcie, przeciąganie, zwolnienie i przycisk kamery. Dotychczasowe pomiary liczby węzłów stały się asercjami regresji. Nie zmieniono cen, mechaniki, wyglądu ani schematu 23. Nadal nie ma pełnego systemu innych map, sprzedaży DLC, sadu ani pomocników; te funkcje będą osobnymi aktualizacjami. Testy headless i Chromium nie mierzą FPS/GPU ani ergonomii na rzeczywistym telefonie. Wdrożenie 0.24.0 wymaga zielonego workflow gałęzi technicznej, następnie fast-forward main i osobnego workflow Pages.

## 0.24.1 — wydanie architektury i pierwszej aktualizacji grafiki

Etap 10 zakończył się pełnym sukcesem w run 48646959471. Gałąź graficzna z czterema rolami modeli Kenney (CC0) przeszła pełną regresję, testy importu oraz Chromium w run 48708817513. Wydanie 0.24.1 łączy oba sprawdzone zestawy zmian. Publiczny workflow przygotowuje modele z archiwum weryfikowanego SHA256, wymaga zaliczenia testów modeli i sprawdza ich obecność w eksporcie. Publikacja następuje wyłącznie po pomyślnym wykonaniu całego build. Zapis nadal schemat 23. Szczegóły: Documentation/KenneyPreview.md.
