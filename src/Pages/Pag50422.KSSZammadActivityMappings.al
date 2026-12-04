page 50422 "KSS Zammad Activity Mappings"
{
    Caption = 'Zammad-Tätigkeitsart-Zuordnung';
    PageType = List;
    SourceTable = "KSS Zammad Activity Mapping";
    UsageCategory = Administration;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Mappings)
            {
                field("Activity Type"; Rec."Activity Type")
                {
                    ApplicationArea = All;
                }
                field("Work Type Code"; Rec."Work Type Code")
                {
                    ApplicationArea = All;
                }
                field("Work Type Description"; Rec."Work Type Description")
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
            action(InsertDefaults)
            {
                ApplicationArea = All;
                Caption = 'Standardzuordnung anlegen';
                ToolTip = 'Legt die Zuordnung der KSS-Tätigkeitsarten an (Aufgabe → TASK, Dokumentation → DOKU, …). Bestehende Zeilen bleiben unverändert; nicht vorhandene Arbeitstypen werden übersprungen.';
                Image = Default;

                trigger OnAction()
                begin
                    AddDefault('Aufgabe', 'TASK');
                    AddDefault('Dokumentation', 'DOKU');
                    AddDefault('Entwicklung', 'ENTW');
                    AddDefault('Implementierung', 'IMPLEME');
                    AddDefault('Schulung', 'TRAINING');
                    AddDefault('Testen', 'TEST');
                    AddDefault('Untersuchung', 'SUPPORT');
                    AddDefault('Beratung', 'BERATUNG');
                    AddDefault('Fahrtzeit', 'FAHRT');
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            actionref(InsertDefaults_Promoted; InsertDefaults) { }
        }
    }

    local procedure AddDefault(ActivityType: Text[50]; WorkTypeCode: Code[10])
    var
        Mapping: Record "KSS Zammad Activity Mapping";
        WorkType: Record "Work Type";
    begin
        if Mapping.Get(ActivityType) then
            exit;
        if not WorkType.Get(WorkTypeCode) then
            exit;
        Mapping.Init();
        Mapping."Activity Type" := ActivityType;
        Mapping."Work Type Code" := WorkTypeCode;
        Mapping.Insert(true);
    end;
}
