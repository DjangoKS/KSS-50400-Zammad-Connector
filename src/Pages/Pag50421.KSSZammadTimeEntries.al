page 50421 "KSS Zammad Time Entries"
{
    Caption = 'Zammad-Zeiteinträge';
    PageType = List;
    SourceTable = "KSS Zammad Time Entry";
    SourceTableView = sorting("Entry Date") order(descending);
    UsageCategory = Lists;
    ApplicationArea = All;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry Date"; Rec."Entry Date")
                {
                    ApplicationArea = All;
                }
                field("Ticket No."; Rec."Ticket No.")
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        OpenTicket();
                    end;
                }
                field("Ticket Title"; Rec."Ticket Title")
                {
                    ApplicationArea = All;
                }
                field("Organization Name"; Rec."Organization Name")
                {
                    ApplicationArea = All;
                }
                field("Time (Hours)"; Rec."Time (Hours)")
                {
                    ApplicationArea = All;
                }
                field("Activity Type"; Rec."Activity Type")
                {
                    ApplicationArea = All;
                }
                field(Comment; Rec.Comment)
                {
                    ApplicationArea = All;
                }
                field("Agent Name"; Rec."Agent Name")
                {
                    ApplicationArea = All;
                }
                field("Customer No."; Rec."Customer No.")
                {
                    ApplicationArea = All;
                    Visible = false;
                }
                field("Job No."; Rec."Job No.")
                {
                    ApplicationArea = All;
                    Editable = not Rec.Transferred;
                    StyleExpr = MissingStyle;
                }
                field("Job Description"; Rec."Job Description")
                {
                    ApplicationArea = All;
                }
                field("Job Task No."; Rec."Job Task No.")
                {
                    ApplicationArea = All;
                    Editable = not Rec.Transferred;
                    StyleExpr = MissingStyle;
                }
                field("Job Task Description"; Rec."Job Task Description")
                {
                    ApplicationArea = All;
                }
                field("Work Type Code"; Rec."Work Type Code")
                {
                    ApplicationArea = All;
                    Editable = not Rec.Transferred;
                }
                field("Resource No."; Rec."Resource No.")
                {
                    ApplicationArea = All;
                    Editable = not Rec.Transferred;
                    StyleExpr = MissingStyle;
                }
                field("Resource Name"; Rec."Resource Name")
                {
                    ApplicationArea = All;
                }
                field("Resource Manually Set"; Rec."Resource Manually Set")
                {
                    ApplicationArea = All;
                    Visible = false;
                }
                field(Transferred; Rec.Transferred)
                {
                    ApplicationArea = All;
                }
                field("Changed in Zammad"; Rec."Changed in Zammad")
                {
                    ApplicationArea = All;
                    StyleExpr = ChangedStyle;
                }
                field("Time Sheet No."; Rec."Time Sheet No.")
                {
                    ApplicationArea = All;
                }
                field("Transferred At"; Rec."Transferred At")
                {
                    ApplicationArea = All;
                    Visible = false;
                }
                field("Zammad Entry ID"; Rec."Zammad Entry ID")
                {
                    ApplicationArea = All;
                    Visible = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Import)
            {
                ApplicationArea = All;
                Caption = 'Zeiten importieren';
                ToolTip = 'Importiert die in Zammad erfassten Zeiten seit dem letzten Import.';
                Image = Import;

                trigger OnAction()
                var
                    ZammadImport: Codeunit "KSS Zammad Import";
                begin
                    ZammadImport.ImportTimeEntries(true);
                    CurrPage.Update(false);
                end;
            }
            action(CreateTimeSheetLines)
            {
                ApplicationArea = All;
                Caption = 'In Arbeitszeitnachweis übertragen';
                ToolTip = 'Überträgt die markierten, vollständigen Einträge in die Arbeitszeitnachweise der Ressourcen.';
                Image = CreateLinesFromTimesheet;

                trigger OnAction()
                var
                    TimeEntry: Record "KSS Zammad Time Entry";
                    TimeSheetMgt: Codeunit "KSS Zammad Time Sheet Mgt.";
                begin
                    CurrPage.SetSelectionFilter(TimeEntry);
                    TimeEntry.SetRange(Transferred, false);
                    TimeSheetMgt.CreateTimeSheetLines(TimeEntry);
                    CurrPage.Update(false);
                end;
            }
            action(AssignResource)
            {
                ApplicationArea = All;
                Caption = 'Agent/Ressource ändern';
                ToolTip = 'Weist den markierten, noch nicht übertragenen Einträgen eine andere Ressource zu, z. B. wenn ein KI- oder Service-Konto die Zeit im Auftrag eines Mitarbeiters erfasst hat.';
                Image = Resource;

                trigger OnAction()
                var
                    TimeEntry: Record "KSS Zammad Time Entry";
                    Resource: Record Resource;
                    ResourceList: Page "Resource List";
                    Updated: Integer;
                    NoneOpenErr: Label 'Unter den markierten Einträgen ist keiner, der noch nicht übertragen wurde.';
                    UpdatedMsg: Label '%1 Einträge wurden der Ressource %2 zugewiesen.', Comment = '%1 = Anzahl, %2 = Ressourcennr.';
                begin
                    CurrPage.SetSelectionFilter(TimeEntry);
                    TimeEntry.SetRange(Transferred, false);
                    if TimeEntry.IsEmpty() then
                        Error(NoneOpenErr);
                    ResourceList.LookupMode(true);
                    if ResourceList.RunModal() <> Action::LookupOK then
                        exit;
                    ResourceList.GetRecord(Resource);
                    if TimeEntry.FindSet(true) then
                        repeat
                            TimeEntry.Validate("Resource No.", Resource."No.");
                            TimeEntry.Modify(true);
                            Updated += 1;
                        until TimeEntry.Next() = 0;
                    Message(UpdatedMsg, Updated, Resource."No.");
                    CurrPage.Update(false);
                end;
            }
            action(OpenInZammad)
            {
                ApplicationArea = All;
                Caption = 'Ticket in Zammad öffnen';
                ToolTip = 'Öffnet das Ticket im Browser.';
                Image = Navigate;

                trigger OnAction()
                begin
                    OpenTicket();
                end;
            }
            action(AcknowledgeChange)
            {
                ApplicationArea = All;
                Caption = 'Änderung als geprüft markieren';
                ToolTip = 'Entfernt den Hinweis „In Zammad geändert“, nachdem die Abweichung geprüft wurde.';
                Image = Approve;

                trigger OnAction()
                var
                    TimeEntry: Record "KSS Zammad Time Entry";
                begin
                    CurrPage.SetSelectionFilter(TimeEntry);
                    TimeEntry.ModifyAll("Changed in Zammad", false);
                end;
            }
        }
        area(Navigation)
        {
            action(Setup)
            {
                ApplicationArea = All;
                Caption = 'Zammad-Einrichtung';
                Image = Setup;
                RunObject = page "KSS Zammad Setup";
                ToolTip = 'Einrichtung der Zammad-Anbindung öffnen.';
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
            actionref(Import_Promoted; Import) { }
            actionref(CreateTimeSheetLines_Promoted; CreateTimeSheetLines) { }
            actionref(OpenInZammad_Promoted; OpenInZammad) { }
        }
        area(Views)
        {
            view(Open)
            {
                Caption = 'Nicht übertragen';
                Filters = where(Transferred = const(false));
            }
            view(Changed)
            {
                Caption = 'In Zammad geändert';
                Filters = where("Changed in Zammad" = const(true));
            }
        }
    }

    var
        MissingStyle: Text;
        ChangedStyle: Text;

    trigger OnAfterGetRecord()
    begin
        MissingStyle := '';
        if (not Rec.Transferred) and (not Rec.IsReadyForTransfer()) then
            MissingStyle := 'Unfavorable';
        ChangedStyle := '';
        if Rec."Changed in Zammad" then
            ChangedStyle := 'Attention';
    end;

    local procedure OpenTicket()
    var
        Setup: Record "KSS Zammad Setup";
    begin
        Setup.GetSetup();
        if (Setup."Base URL" <> '') and (Rec."Ticket ID" <> 0) then
            Hyperlink(Setup.TicketUrl(Rec."Ticket ID"));
    end;
}
