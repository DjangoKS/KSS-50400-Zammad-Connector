page 50424 "KSS Zammad Agent Mappings"
{
    Caption = 'Zammad-Agent-Zuordnung';
    PageType = List;
    SourceTable = "KSS Zammad Agent Mapping";
    UsageCategory = Administration;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Mappings)
            {
                field("Agent E-Mail"; Rec."Agent E-Mail")
                {
                    ApplicationArea = All;
                }
                field("Resource No."; Rec."Resource No.")
                {
                    ApplicationArea = All;
                }
                field("Resource Name"; Rec."Resource Name")
                {
                    ApplicationArea = All;
                }
                field(Description; Rec.Description)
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
            action(ApplyToOpenEntries)
            {
                ApplicationArea = All;
                Caption = 'Auf offene Einträge anwenden';
                ToolTip = 'Ordnet allen noch nicht übertragenen Zeiteinträgen, deren Ressource nicht manuell geändert wurde, die Ressource gemäß dieser Zuordnung neu zu.';
                Image = Apply;

                trigger OnAction()
                var
                    ZammadImport: Codeunit "KSS Zammad Import";
                    UpdatedMsg: Label '%1 Einträge wurden neu zugeordnet.', Comment = '%1 = Anzahl';
                begin
                    Message(UpdatedMsg, ZammadImport.ReapplyAgentMapping());
                end;
            }
        }
    }
}
