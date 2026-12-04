codeunit 50413 "KSS Zammad Time Sheet Mgt."
{
    // Erzeugt aus Zammad-Zeiteinträgen Zeilen in den Arbeitszeitnachweisen der Ressourcen.
    // Jeder Eintrag merkt sich Arbeitszeitnachweis- und Zeilennummer (feste Verknüpfung).

    var
        TimeSheetsCreated: Integer;
        EntriesProcessed: Integer;
        EntriesSkipped: Integer;
        SkipReasons: TextBuilder;

    procedure CreateTimeSheetLines(var TimeEntry: Record "KSS Zammad Time Entry")
    var
        ResultMsg: Label '%1 Zeile(n) übertragen, %2 Arbeitszeitnachweis(e) neu angelegt, %3 übersprungen.', Comment = '%1 = übertragen, %2 = neu, %3 = übersprungen';
        SkippedMsg: Label '\\Übersprungen:\%1', Comment = '%1 = Gründe';
    begin
        if TimeEntry.FindSet(true) then
            repeat
                ProcessEntry(TimeEntry);
            until TimeEntry.Next() = 0;

        if EntriesSkipped = 0 then
            Message(ResultMsg, EntriesProcessed, TimeSheetsCreated, EntriesSkipped)
        else
            Message(ResultMsg + SkippedMsg, EntriesProcessed, TimeSheetsCreated, EntriesSkipped, SkipReasons.ToText());
    end;

    local procedure ProcessEntry(var TimeEntry: Record "KSS Zammad Time Entry")
    var
        TimeSheetHeader: Record "Time Sheet Header";
        TimeSheetLine: Record "Time Sheet Line";
        TimeSheetDetail: Record "Time Sheet Detail";
        LineNo: Integer;
    begin
        if TimeEntry.Transferred then
            exit;
        if not TimeEntry.IsReadyForTransfer() then begin
            Skip(TimeEntry, MissingFieldsText(TimeEntry));
            exit;
        end;

        if not FindOrCreateTimeSheet(TimeEntry."Resource No.", TimeEntry."Entry Date", TimeSheetHeader) then begin
            Skip(TimeEntry, 'Arbeitszeitnachweis konnte nicht angelegt werden (Ressource/Nummernserie prüfen)');
            exit;
        end;

        TimeSheetLine.SetRange("Time Sheet No.", TimeSheetHeader."No.");
        if TimeSheetLine.FindLast() then
            LineNo := TimeSheetLine."Line No." + 10000
        else
            LineNo := 10000;

        TimeSheetLine.Init();
        TimeSheetLine."Time Sheet No." := TimeSheetHeader."No.";
        TimeSheetLine."Line No." := LineNo;
        TimeSheetLine."Time Sheet Starting Date" := TimeSheetHeader."Starting Date";
        TimeSheetLine.Type := TimeSheetLine.Type::Job;
        TimeSheetLine."Job No." := TimeEntry."Job No.";
        TimeSheetLine."Job Task No." := TimeEntry."Job Task No.";
        TimeSheetLine."Work Type Code" := TimeEntry."Work Type Code";
        TimeSheetLine.Description := CopyStr(BuildDescription(TimeEntry), 1, MaxStrLen(TimeSheetLine.Description));
        TimeSheetLine.Status := TimeSheetLine.Status::Open;
        TimeSheetLine.Insert(true);

        TimeSheetDetail.Init();
        TimeSheetDetail."Time Sheet No." := TimeSheetLine."Time Sheet No.";
        TimeSheetDetail."Time Sheet Line No." := TimeSheetLine."Line No.";
        TimeSheetDetail.Date := TimeEntry."Entry Date";
        TimeSheetDetail.Type := TimeSheetDetail.Type::Job;
        TimeSheetDetail."Resource No." := TimeSheetHeader."Resource No.";
        TimeSheetDetail."Job No." := TimeEntry."Job No.";
        TimeSheetDetail."Job Task No." := TimeEntry."Job Task No.";
        TimeSheetDetail.Quantity := TimeEntry."Time (Hours)";
        TimeSheetDetail.Status := TimeSheetDetail.Status::Open;
        TimeSheetDetail.Insert(true);

        TimeSheetLine."Total Quantity" := TimeEntry."Time (Hours)";
        TimeSheetLine.Modify(true);

        TimeEntry.Transferred := true;
        TimeEntry."Time Sheet No." := TimeSheetLine."Time Sheet No.";
        TimeEntry."Time Sheet Line No." := TimeSheetLine."Line No.";
        TimeEntry."Transferred At" := CurrentDateTime();
        TimeEntry."Changed in Zammad" := false;
        TimeEntry.Modify(true);
        EntriesProcessed += 1;
    end;

    local procedure BuildDescription(TimeEntry: Record "KSS Zammad Time Entry"): Text
    begin
        // Ticketnummer voranstellen, damit die Herkunft auf Projektposten und Rechnung erkennbar bleibt
        if (TimeEntry.Comment <> '') and (TimeEntry.Comment <> TimeEntry."Ticket Title") then
            exit(StrSubstNo('#%1 %2 - %3', TimeEntry."Ticket No.", TimeEntry."Ticket Title", TimeEntry.Comment));
        exit(StrSubstNo('#%1 %2', TimeEntry."Ticket No.", TimeEntry."Ticket Title"));
    end;

    local procedure MissingFieldsText(TimeEntry: Record "KSS Zammad Time Entry"): Text
    var
        Missing: TextBuilder;
    begin
        if TimeEntry."Job No." = '' then
            Missing.Append('Projekt ');
        if TimeEntry."Job Task No." = '' then
            Missing.Append('Projektaufgabe ');
        if TimeEntry."Resource No." = '' then
            Missing.Append('Ressource ');
        if TimeEntry."Entry Date" = 0D then
            Missing.Append('Datum ');
        if TimeEntry."Time (Hours)" <= 0 then
            Missing.Append('Zeit ');
        exit('fehlt: ' + Missing.ToText().Trim());
    end;

    local procedure Skip(TimeEntry: Record "KSS Zammad Time Entry"; Reason: Text)
    begin
        EntriesSkipped += 1;
        if EntriesSkipped <= 20 then
            SkipReasons.AppendLine(StrSubstNo('#%1 (%2): %3', TimeEntry."Ticket No.", TimeEntry."Entry Date", Reason));
    end;

    local procedure FindOrCreateTimeSheet(ResourceNo: Code[20]; EntryDate: Date; var TimeSheetHeader: Record "Time Sheet Header"): Boolean
    var
        Resource: Record Resource;
        ResourcesSetup: Record "Resources Setup";
        NoSeries: Codeunit "No. Series";
        StartDate: Date;
        WeekLbl: Label 'Woche %1/%2', Comment = '%1 = KW, %2 = Jahr';
    begin
        TimeSheetHeader.Reset();
        TimeSheetHeader.SetRange("Resource No.", ResourceNo);
        TimeSheetHeader.SetFilter("Starting Date", '<=%1', EntryDate);
        TimeSheetHeader.SetFilter("Ending Date", '>=%1', EntryDate);
        if TimeSheetHeader.FindFirst() then
            exit(true);

        if not Resource.Get(ResourceNo) then
            exit(false);
        if not ResourcesSetup.Get() then
            exit(false);
        if ResourcesSetup."Time Sheet Nos." = '' then
            exit(false);

        StartDate := CalcDate('<-CW>', EntryDate);
        TimeSheetHeader.Init();
        TimeSheetHeader."No." := NoSeries.GetNextNo(ResourcesSetup."Time Sheet Nos.");
        TimeSheetHeader."Resource No." := ResourceNo;
        TimeSheetHeader."Starting Date" := StartDate;
        TimeSheetHeader."Ending Date" := CalcDate('<CW>', EntryDate);
        TimeSheetHeader."Owner User ID" := Resource."Time Sheet Owner User ID";
        TimeSheetHeader."Approver User ID" := Resource."Time Sheet Approver User ID";
        TimeSheetHeader.Description := CopyStr(StrSubstNo(WeekLbl, Date2DWY(EntryDate, 2), Date2DWY(EntryDate, 3)), 1, MaxStrLen(TimeSheetHeader.Description));
        if not TimeSheetHeader.Insert(true) then
            exit(false);
        TimeSheetsCreated += 1;
        exit(true);
    end;

    procedure ResetEntriesForTimeSheet(TimeSheetNo: Code[20]; TimeSheetLineNo: Integer)
    var
        TimeEntry: Record "KSS Zammad Time Entry";
        TimeEntryToReset: Record "KSS Zammad Time Entry";
    begin
        // TimeSheetLineNo = 0: alle Einträge des Arbeitszeitnachweises freigeben
        TimeEntry.SetCurrentKey("Time Sheet No.", "Time Sheet Line No.");
        TimeEntry.SetRange("Time Sheet No.", TimeSheetNo);
        if TimeSheetLineNo <> 0 then
            TimeEntry.SetRange("Time Sheet Line No.", TimeSheetLineNo);
        // Über eine zweite Variable ändern, da die Filterfelder selbst geändert werden
        if TimeEntry.FindSet() then
            repeat
                TimeEntryToReset.Get(TimeEntry."Entry No.");
                TimeEntryToReset.Transferred := false;
                TimeEntryToReset."Time Sheet No." := '';
                TimeEntryToReset."Time Sheet Line No." := 0;
                TimeEntryToReset."Transferred At" := 0DT;
                TimeEntryToReset.Modify();
            until TimeEntry.Next() = 0;
    end;
}
