page 50420 "KSS Zammad Setup"
{
    Caption = 'Zammad-Einrichtung';
    PageType = Card;
    SourceTable = "KSS Zammad Setup";
    UsageCategory = Administration;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Connection)
            {
                Caption = 'Verbindung';

                field("Base URL"; Rec."Base URL")
                {
                    ApplicationArea = All;
                }
                field(TokenStatus; TokenStatusText)
                {
                    ApplicationArea = All;
                    Caption = 'API-Token';
                    ToolTip = 'Zeigt, ob ein API-Token hinterlegt ist. Das Token liegt verschlüsselt im Isolated Storage, nicht in der Tabelle.';
                    Editable = false;
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                }
            }
            group(Import)
            {
                Caption = 'Zeitimport';

                field("Import Days Back"; Rec."Import Days Back")
                {
                    ApplicationArea = All;
                }
                field("Import Overlap (Hours)"; Rec."Import Overlap (Hours)")
                {
                    ApplicationArea = All;
                }
                field("Default Work Type Code"; Rec."Default Work Type Code")
                {
                    ApplicationArea = All;
                }
                field("Last Import DateTime"; Rec."Last Import DateTime")
                {
                    ApplicationArea = All;
                    ToolTip = 'Zeitpunkt des letzten Imports. Leeren, um wieder ab „Import Tage zurück“ zu importieren.';
                    Editable = true;
                }
            }
            group(Fields)
            {
                Caption = 'Zammad-Felder';

                field("Org. Customer No. Field"; Rec."Org. Customer No. Field")
                {
                    ApplicationArea = All;
                }
                field("Org. Job No. Field"; Rec."Org. Job No. Field")
                {
                    ApplicationArea = All;
                }
                field("Ticket Job Task Field"; Rec."Ticket Job Task Field")
                {
                    ApplicationArea = All;
                }
                field("Last Customer Sync"; Rec."Last Customer Sync")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetToken)
            {
                ApplicationArea = All;
                Caption = 'Token festlegen';
                ToolTip = 'API-Token des Zammad-Benutzers für die Schnittstelle eingeben (Zammad: Profil → Token-Zugriff).';
                Image = EncryptionKeys;

                trigger OnAction()
                var
                    TokenDialog: Page "KSS Zammad Token Dialog";
                begin
                    if TokenDialog.RunModal() = Action::OK then begin
                        Rec.SetToken(TokenDialog.GetToken());
                        UpdateTokenStatus();
                    end;
                end;
            }
            action(TestConnection)
            {
                ApplicationArea = All;
                Caption = 'Verbindung testen';
                ToolTip = 'Meldet sich mit dem Token bei Zammad an und zeigt den Benutzer an.';
                Image = TestFile;

                trigger OnAction()
                var
                    ZammadApi: Codeunit "KSS Zammad API";
                    SuccessMsg: Label 'Verbindung erfolgreich. Angemeldet als %1.', Comment = '%1 = Benutzer';
                begin
                    CurrPage.SaveRecord();
                    Message(SuccessMsg, ZammadApi.TestConnection());
                end;
            }
            action(SyncCustomers)
            {
                ApplicationArea = All;
                Caption = 'Kunden synchronisieren';
                ToolTip = 'Überträgt alle Debitoren mit „In Zammad anlegen“ samt Kontaktpersonen nach Zammad.';
                Image = Refresh;

                trigger OnAction()
                var
                    CustomerSync: Codeunit "KSS Zammad Customer Sync";
                begin
                    CustomerSync.SyncAllCustomers(true);
                end;
            }
            action(ImportTimes)
            {
                ApplicationArea = All;
                Caption = 'Zeiten importieren';
                ToolTip = 'Importiert die in Zammad erfassten Zeiten.';
                Image = Import;

                trigger OnAction()
                var
                    ZammadImport: Codeunit "KSS Zammad Import";
                begin
                    ZammadImport.ImportTimeEntries(true);
                end;
            }
        }
        area(Navigation)
        {
            action(TimeEntries)
            {
                ApplicationArea = All;
                Caption = 'Zammad-Zeiteinträge';
                Image = Timesheet;
                RunObject = page "KSS Zammad Time Entries";
                ToolTip = 'Importierte Zeiteinträge anzeigen.';
            }
            action(ActivityMappings)
            {
                ApplicationArea = All;
                Caption = 'Tätigkeitsart-Zuordnung';
                Image = Relationship;
                RunObject = page "KSS Zammad Activity Mappings";
                ToolTip = 'Zammad-Tätigkeitsarten den BC-Arbeitstypen zuordnen.';
            }
            action(AgentMappings)
            {
                ApplicationArea = All;
                Caption = 'Agent-Zuordnung';
                Image = Resource;
                RunObject = page "KSS Zammad Agent Mappings";
                ToolTip = 'Zammad-Agents (z. B. KI- oder Service-Konten) einer BC-Ressource zuordnen.';
            }
        }
        area(Promoted)
        {
            actionref(SetToken_Promoted; SetToken) { }
            actionref(TestConnection_Promoted; TestConnection) { }
            actionref(SyncCustomers_Promoted; SyncCustomers) { }
            actionref(ImportTimes_Promoted; ImportTimes) { }
        }
    }

    var
        TokenStatusText: Text;

    trigger OnOpenPage()
    begin
        Rec.GetSetup();
        UpdateTokenStatus();
    end;

    local procedure UpdateTokenStatus()
    begin
        if Rec.HasToken() then
            TokenStatusText := 'hinterlegt'
        else
            TokenStatusText := 'fehlt';
    end;
}
