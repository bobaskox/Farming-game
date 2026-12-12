# Halfling Home — etapy 1–3

## Zakres prototypu
- Trzy pomieszczenia: sypialnia, kuchnia, salon. Wejście przez Home / Enter home.
- Wnętrze korzysta z istniejącego halflinga, sterowania, czasu i snu.
- Decorate: siatka 16 × 16, kratka 0,5 jednostki świata; trzy ruchome meble (wardrobe, chair, side_table); obrót o 90°.
- Zatwierdzenie sprawdza kolizje, dostęp do drzwi, łóżka i pomieszczeń. Anulowanie nie zmienia właściwej pozycji.
- Dotychczasowe łóżko, blat kuchenny i kominek pozostają stałe.

## Zapis
Schema 24 dodaje wyłącznie zatwierdzone położenie i orientację każdego z trzech mebli w polu home_layout. Lokalne współrzędne siatki nie są współrzędnymi farmy. Zapis podczas edycji pomija podgląd. Po wczytaniu gracz wraca bezpiecznie przed dom, a wyposażenie odzyskuje ostatnie zatwierdzone położenie.

Starsze schematy bez home_layout otrzymują układ początkowy dokładnie raz w ramach migracji. Zachowane są dotychczasowe pola i kontrola dostępności zawartości wprowadzona w schemacie 23. Nieprawidłowe dane układu są odrzucane przez walidator; istniejąca procedura odzyskuje poprawną kopię zapasową, jeśli jest dostępna. Nieznane identyfikatory mebli chronią zapis i kopię zapasową przed nadpisaniem. Nie ma jeszcze magazynu umożliwiającego przeniesienie nieobsługiwanych mebli.

## Testy
Tests/halfling_home.gd obejmuje wejście, wyjście, dostępność pokoi, sen, siatkę, obrót, anulowanie, pozycje niedozwolone, wymiary przycisków mobilnych, rzeczywisty zapis i odczyt, migrację schematu 23, odtwarzanie wnętrza, nieprawidłowe dane oraz ochronę kopii zapasowych. Tests/architecture.gd zachowuje testy migracji dawnych plików i zawartości dodatków. Wyniki należy sprawdzić w GitHub Actions przed publikacją.

## Poza zakresem
Kupiec, zakupy, schowek mebli, nowe wyposażenie, ceny, nowe pomieszczenia i rozbudowa pozostają do uzgodnienia z właścicielem. Nie zmieniano ekonomii ani zasad istniejących budynków. Wymiary i wybór ruchomych mebli pozostają robocze.
