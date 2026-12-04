tableextension 50405 "KSS Zammad Time Sheet Header" extends "Time Sheet Header"
{
    trigger OnBeforeDelete()
    var
        ZammadTimeSheet: Codeunit "KSS Zammad Time Sheet Mgt.";
    begin
        // Beim Löschen eines Arbeitszeitnachweises die zugehörigen Zammad-Einträge wieder freigeben
        ZammadTimeSheet.ResetEntriesForTimeSheet(Rec."No.", 0);
    end;
}
