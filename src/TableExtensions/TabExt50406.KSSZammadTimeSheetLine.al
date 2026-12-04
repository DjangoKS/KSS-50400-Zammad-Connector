tableextension 50406 "KSS Zammad Time Sheet Line" extends "Time Sheet Line"
{
    trigger OnBeforeDelete()
    var
        ZammadTimeSheet: Codeunit "KSS Zammad Time Sheet Mgt.";
    begin
        // Beim Löschen einer Zeile den zugehörigen Zammad-Eintrag wieder freigeben
        ZammadTimeSheet.ResetEntriesForTimeSheet(Rec."Time Sheet No.", Rec."Line No.");
    end;
}
