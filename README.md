# KSS-50400-Zammad-Connector

Business-Central-Erweiterung (Kronast Software Services), die BC mit dem Ticketsystem **Zammad** verbindet. Sie löst den YouTrack-Connector (50110–50119) ab, kann aber parallel installiert bleiben.

- **Kunden-Sync BC → Zammad:** Nur Debitoren mit „In Zammad anlegen“ werden als Organisation übertragen, ihre Kontaktpersonen mit E-Mail als Zammad-Kunden. BC ist führend, nichts wird aus Zammad zurückgeschrieben.
- **Zeitimport Zammad → BC:** Die in Zammad erfassten Zeiten (Zeiterfassung am Ticket) werden importiert. Projekt, Projektaufgabe, Arbeitstyp und Ressource werden automatisch ermittelt.
- **Arbeitszeitnachweise:** Vollständige Einträge werden in die Arbeitszeitnachweise der Ressourcen übertragen und bleiben fest mit der Zeile verknüpft. Wird die Zeile oder der Nachweis gelöscht, wird der Eintrag wieder freigegeben.

Objekt-IDs: **50400–50449**

## Objekte

| Typ | ID | Name |
|---|---|---|
| Tabelle | 50400 | KSS Zammad Setup |
| Tabelle | 50401 | KSS Zammad Time Entry |
| Tabelle | 50402 | KSS Zammad Activity Mapping |
| Tabelle | 50408 | KSS Zammad Agent Mapping |
| Tabellenerw. | 50403 | Debitor: In Zammad anlegen, Standardprojekt, Org.-ID |
| Tabellenerw. | 50404 | Projektaufgabe: Zammad-Standard |
| Tabellenerw. | 50405/50406 | Arbeitszeitnachweis Kopf/Zeile: Freigabe beim Löschen |
| Tabellenerw. | 50407 | Ressource: Zammad-Agent E-Mail |
| Codeunit | 50410 | KSS Zammad API (HTTP/JSON, Token-Auth) |
| Codeunit | 50411 | KSS Zammad Import (auch als Aufgabenwarteschlange) |
| Codeunit | 50412 | KSS Zammad Customer Sync (auch als Aufgabenwarteschlange) |
| Codeunit | 50413 | KSS Zammad Time Sheet Mgt. |
| Seiten | 50420–50424 | Einrichtung, Zeiteinträge, Tätigkeitsart-Zuordnung, Token-Dialog, Agent-Zuordnung |
| Seitenerw. | 50430–50432 | Debitorenkarte, Projektaufgaben, Ressourcenkarte |
| Berechtigungssatz | 50440 | KSS ZAMMAD |

## So wird zugeordnet

| BC-Feld | Quelle |
|---|---|
| Debitor | Organisationsfeld `bc_customer_no`, sonst die Zammad-Org.-ID am Debitor |
| Projekt | Organisationsfeld `bc_job_no`, sonst „Zammad-Standardprojekt“ am Debitor |
| Projektaufgabe | Ticketfeld `bc_job_task_no` (optional), sonst die Aufgabe mit **„Zammad-Standard“** im Projekt |
| Arbeitstyp | Tätigkeitsart aus Zammad über die Tätigkeitsart-Zuordnung, sonst Standard-Arbeitstyp |
| Ressource | 1. **Agent-Zuordnung** (Agent-E-Mail → Ressource), 2. „Zammad-Agent E-Mail“ an der Ressource, 3. über den Namen |
| Datum / Menge | Erfassungsdatum / Minuten ÷ 60 |
| Beschreibung | `#Ticketnr. Titel - erste Zeile der Notiz`, eine angehängte Dauer wie „(90 Min.)“ wird entfernt |

Bereits importierte Einträge werden aktualisiert, solange sie nicht übertragen sind. Manuelle Korrekturen an Projekt, Aufgabe, Arbeitstyp und Ressource bleiben erhalten. Einzelne Einträge lassen sich über **Agent/Ressource ändern** umhängen; sie werden dann als „Ressource manuell geändert“ markiert und von der Agent-Zuordnung nicht mehr überschrieben. Wurde ein Eintrag nach der Übertragung in Zammad geändert, wird er mit **„In Zammad geändert“** markiert und nicht stillschweigend überschrieben.

## Einrichtung

### Zammad
1. **Benutzer für die Schnittstelle** anlegen, z. B. `bc-connector@kss-kronast.de`, mit einer eigenen Rolle „BC Connector“:
   - `ticket.agent` mit Lesezugriff auf alle Gruppen, um Tickets zu lesen
   - `admin.time_accounting`, **notwendig**: ohne dieses Recht liefern `/tickets/{id}/time_accountings` und `/time_accounting/types` HTTP 403
   - `admin.organization` und `admin.user` für den Kunden-Sync
2. Als Admin beim Benutzer **„Ansicht wechseln“**, dann unter **Profil → Token-Zugriff** ein Token mit genau diesen vier Berechtigungen erstellen.
3. **Objektfelder** anlegen (Admin → Objekte), danach „Änderungen übernehmen“:
   - Organisation: `bc_customer_no` (Text), `bc_job_no` (Text)
   - Ticket (optional): `bc_job_task_no` (Text) zum Übersteuern der Projektaufgabe
4. **Tätigkeitsarten** (Admin → Zeiterfassung) so benennen wie in der Tätigkeitsart-Zuordnung: Aufgabe, Dokumentation, Entwicklung, Implementierung, Schulung, Testen, Untersuchung, Beratung, Fahrtzeit.

### Business Central
1. Arbeitstyp **FAHRT** anlegen (gleicher Stundensatz wie die Arbeit), falls noch nicht vorhanden.
2. Unter **Erweiterungsverwaltung → Konfigurieren** „HttpClient-Anforderungen zulassen“ aktivieren (nur in Sandboxen nötig).
3. Berechtigungssatz **KSS ZAMMAD** zuweisen.
4. **Zammad-Einrichtung** öffnen: URL eintragen → **Token festlegen** → **Aktiviert** → **Verbindung testen**.
5. **Tätigkeitsart-Zuordnung** → **Standardzuordnung anlegen**.
6. Ressourcen: **Zammad-Agent E-Mail** eintragen. Arbeitszeitnachweis-Besitzer und Genehmiger müssen gesetzt sein.
   Erfasst ein KI- oder Service-Konto (z. B. johann.grok@kss-kronast.de) Zeiten im Auftrag eines Mitarbeiters, dieses Konto unter **Agent-Zuordnung** der Ressource des Mitarbeiters zuordnen und **Auf offene Einträge anwenden**.
7. Debitoren: **In Zammad anlegen** und **Zammad-Standardprojekt** setzen, dann **Kunden synchronisieren**.
8. Projekte: je Projekt genau eine Projektaufgabe als **Zammad-Standard** markieren, z. B. die Zeile des laufenden Jahres. Beim Jahreswechsel setzt du das Häkchen um.
9. Optional als Aufgabenwarteschlangenposten: Codeunit **50411** (Zeitimport, z. B. täglich) und **50412** (Kunden-Sync).

## Ablauf im Alltag
1. In Zammad am Ticket arbeiten und die Zeit mit Tätigkeitsart erfassen.
2. In BC **Zammad-Zeiteinträge → Zeiten importieren** ausführen, oder die Aufgabenwarteschlange erledigt das.
3. Rot markierte Zeilen ergänzen. Rot heißt: Projekt, Aufgabe oder Ressource fehlt.
4. Einträge markieren → **In Arbeitszeitnachweis übertragen** → Arbeitszeitnachweise wie gewohnt freigeben, buchen und abrechnen.

## Testergebnisse (Zammad 7.2.3, 06.12.2026)
- Ticketliste, Organisationen samt BC-Feldern, Zeiteinträge, Artikel, Agent und Tätigkeitsarten werden mit den Rechten des Schnittstellen-Benutzers so geliefert, wie der Connector sie erwartet. Beispiel: `time_unit` ist `"25.0"`, das Datum kommt als ISO-Zeitstempel, der Artikel als HTML.
- `/api/v1/users/search` liefert ohne Elasticsearch keine Treffer. Der Kunden-Sync nutzt deshalb die Benutzerliste.
- Zammad zeigt den Zeit-Dialog nur für Tickets, die die Bedingung unter Admin → Zeiterfassung erfüllen. Sie steht jetzt auf „Status ist nicht zusammengeführt“.

## Bekannte Punkte / im Test prüfen
- Der Ticket-Abruf nutzt `GET /api/v1/tickets?sort_by=updated_at&order_by=desc`. Wenn Zammad die Sortierung nicht anwendet, liest der Import alle Seiten. Das ist langsamer, liefert aber dasselbe Ergebnis.
- Zammad hat am Zeiteintrag kein eigenes Kommentarfeld. Als Kommentar dient die erste Zeile des Artikels, an dem die Zeit erfasst wurde.
- Der Kunden-Sync ändert bei bestehenden Zammad-Benutzern nur die Organisation, nicht Name oder Rollen.
