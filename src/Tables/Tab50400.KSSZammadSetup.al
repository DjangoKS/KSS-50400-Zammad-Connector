table 50400 "KSS Zammad Setup"
{
    Caption = 'Zammad-Einrichtung';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primärschlüssel';
        }
        field(10; "Base URL"; Text[250])
        {
            Caption = 'Zammad-URL';
            ToolTip = 'Adresse der Zammad-Instanz, z. B. https://support.kss-kronast.de (ohne / am Ende).';

            trigger OnValidate()
            begin
                "Base URL" := DelChr("Base URL", '>', '/');
            end;
        }
        field(11; Enabled; Boolean)
        {
            Caption = 'Aktiviert';
            ToolTip = 'Nur wenn aktiviert, werden Aufrufe an Zammad gesendet.';

            trigger OnValidate()
            begin
                if Enabled then begin
                    TestField("Base URL");
                    if not HasToken() then
                        Error(NoTokenErr);
                end;
            end;
        }
        field(20; "Import Days Back"; Integer)
        {
            Caption = 'Import Tage zurück';
            ToolTip = 'Beim ersten Import (bzw. wenn noch kein Importzeitpunkt vorhanden ist) werden Tickets berücksichtigt, die in diesem Zeitraum geändert wurden.';
            InitValue = 35;
            MinValue = 1;
        }
        field(21; "Import Overlap (Hours)"; Integer)
        {
            Caption = 'Überlappung Import (Std.)';
            ToolTip = 'Sicherheitsabstand: Der Import beginnt so viele Stunden vor dem letzten Importzeitpunkt. Bereits importierte Einträge werden nicht doppelt angelegt.';
            InitValue = 24;
            MinValue = 0;
        }
        field(22; "Default Work Type Code"; Code[10])
        {
            Caption = 'Standard-Arbeitstyp';
            ToolTip = 'Wird verwendet, wenn für die Tätigkeitsart aus Zammad keine Zuordnung existiert.';
            TableRelation = "Work Type";
        }
        field(23; "Ticket Job Task Field"; Text[50])
        {
            Caption = 'Ticketfeld Projektaufgabe';
            ToolTip = 'Name des Zammad-Ticketfelds, mit dem die Standard-Projektaufgabe je Ticket übersteuert werden kann (leer = nicht verwenden).';
            InitValue = 'bc_job_task_no';
        }
        field(24; "Org. Customer No. Field"; Text[50])
        {
            Caption = 'Org.-Feld Debitorennr.';
            ToolTip = 'Name des Organisationsfelds in Zammad, das die BC-Debitorennummer enthält.';
            InitValue = 'bc_customer_no';
        }
        field(25; "Org. Job No. Field"; Text[50])
        {
            Caption = 'Org.-Feld Projektnr.';
            ToolTip = 'Name des Organisationsfelds in Zammad, das die BC-Projektnummer enthält.';
            InitValue = 'bc_job_no';
        }
        field(30; "Last Import DateTime"; DateTime)
        {
            Caption = 'Letzter Import';
            Editable = false;
        }
        field(31; "Last Customer Sync"; DateTime)
        {
            Caption = 'Letzter Kunden-Sync';
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }

    var
        TokenKeyTok: Label 'KSSZammadApiToken', Locked = true;
        NoTokenErr: Label 'Es ist kein API-Token hinterlegt. Bitte zuerst „Token festlegen“ ausführen.';

    procedure GetSetup()
    begin
        if not Get() then begin
            Init();
            Insert();
        end;
    end;

    [NonDebuggable]
    procedure SetToken(NewToken: Text)
    begin
        if NewToken = '' then begin
            if IsolatedStorage.Contains(TokenKeyTok, DataScope::Company) then
                IsolatedStorage.Delete(TokenKeyTok, DataScope::Company);
            exit;
        end;
        IsolatedStorage.Set(TokenKeyTok, NewToken, DataScope::Company);
    end;

    [NonDebuggable]
    procedure GetToken(): SecretText
    var
        Token: SecretText;
    begin
        if not IsolatedStorage.Get(TokenKeyTok, DataScope::Company, Token) then
            Error(NoTokenErr);
        exit(Token);
    end;

    procedure HasToken(): Boolean
    begin
        exit(IsolatedStorage.Contains(TokenKeyTok, DataScope::Company));
    end;

    procedure TicketUrl(TicketId: Integer): Text
    begin
        exit(StrSubstNo('%1/#ticket/zoom/%2', "Base URL", TicketId));
    end;
}
