codeunit 50411 "KSS Zammad Import"
{
    // Importiert die in Zammad erfassten Zeiten (time_accountings) in die Tabelle "KSS Zammad Time Entry"
    // und ermittelt Projekt, Projektaufgabe, Arbeitstyp und Ressource.
    // Kann als Aufgabenwarteschlangenposten laufen (OnRun).

    trigger OnRun()
    begin
        ImportTimeEntries(false);
    end;

    var
        Setup: Record "KSS Zammad Setup";
        ZammadApi: Codeunit "KSS Zammad API";
        TypeNames: Dictionary of [Integer, Text];
        UserNames: Dictionary of [Integer, Text];
        UserEmails: Dictionary of [Integer, Text];
        OrgNames: Dictionary of [Integer, Text];
        OrgCustomerNos: Dictionary of [Integer, Text];
        OrgJobNos: Dictionary of [Integer, Text];
        NewCount: Integer;
        UpdatedCount: Integer;
        ChangedAfterTransferCount: Integer;
        PageSize: Integer;

    procedure ImportTimeEntries(ShowResult: Boolean)
    var
        Tickets: JsonToken;
        Ticket: JsonToken;
        Since: DateTime;
        TicketUpdatedAt: DateTime;
        PreviousUpdatedAt: DateTime;
        StartedAt: DateTime;
        Overlap: Duration;
        PageNo: Integer;
        PageIsDescending: Boolean;
        AllOlder: Boolean;
        ResultMsg: Label 'Zammad-Import abgeschlossen: %1 neue Einträge, %2 aktualisiert, %3 nach Übertragung in Zammad geändert (bitte prüfen).', Comment = '%1 = neu, %2 = aktualisiert, %3 = geändert';
    begin
        Setup.GetSetup();
        StartedAt := CurrentDateTime();
        PageSize := 100;

        if Setup."Last Import DateTime" <> 0DT then begin
            Overlap := Setup."Import Overlap (Hours)" * 3600000;
            Since := Setup."Last Import DateTime" - Overlap;
        end else
            Since := CreateDateTime(Today() - Setup."Import Days Back", 0T);

        LoadTypeNames();

        PageNo := 1;
        repeat
            ZammadApi.GetJson(StrSubstNo('/api/v1/tickets?page=%1&per_page=%2&sort_by=updated_at&order_by=desc', PageNo, PageSize), Tickets);
            if not Tickets.IsArray() then
                break;

            PageIsDescending := true;
            AllOlder := true;
            PreviousUpdatedAt := 0DT;
            foreach Ticket in Tickets.AsArray() do begin
                TicketUpdatedAt := ZammadApi.GetDateTime(Ticket, 'updated_at');
                if (PreviousUpdatedAt <> 0DT) and (TicketUpdatedAt > PreviousUpdatedAt) then
                    PageIsDescending := false;
                PreviousUpdatedAt := TicketUpdatedAt;

                if TicketUpdatedAt >= Since then begin
                    AllOlder := false;
                    ImportTicket(Ticket);
                end;
            end;

            PageNo += 1;
            // Frühzeitig abbrechen nur, wenn Zammad wirklich absteigend nach Änderungsdatum sortiert
            // und die ganze Seite älter als der Importzeitraum ist.
            if PageIsDescending and AllOlder then
                break;
        until Tickets.AsArray().Count() < PageSize;

        Setup.Get();
        Setup."Last Import DateTime" := StartedAt;
        Setup.Modify();

        if ShowResult then
            Message(ResultMsg, NewCount, UpdatedCount, ChangedAfterTransferCount);
    end;

    local procedure ImportTicket(Ticket: JsonToken)
    var
        Entries: JsonToken;
        Entry: JsonToken;
        TicketId: Integer;
    begin
        TicketId := ZammadApi.GetInteger(Ticket, 'id');
        if TicketId = 0 then
            exit;
        ZammadApi.GetJson(StrSubstNo('/api/v1/tickets/%1/time_accountings', TicketId), Entries);
        if not Entries.IsArray() then
            exit;
        foreach Entry in Entries.AsArray() do
            ImportEntry(Ticket, Entry);
    end;

    local procedure ImportEntry(Ticket: JsonToken; Entry: JsonToken)
    var
        TimeEntry: Record "KSS Zammad Time Entry";
        ZammadId: Integer;
        UpdatedAt: DateTime;
    begin
        ZammadId := ZammadApi.GetInteger(Entry, 'id');
        if ZammadId = 0 then
            exit;
        UpdatedAt := ZammadApi.GetDateTime(Entry, 'updated_at');

        TimeEntry.SetCurrentKey("Zammad Entry ID");
        TimeEntry.SetRange("Zammad Entry ID", ZammadId);
        if TimeEntry.FindFirst() then begin
            if TimeEntry."Zammad Updated At" = UpdatedAt then
                exit;
            if TimeEntry.Transferred then begin
                TimeEntry."Changed in Zammad" := true;
                TimeEntry."Zammad Updated At" := UpdatedAt;
                TimeEntry.Modify(true);
                ChangedAfterTransferCount += 1;
                exit;
            end;
            FillFromZammad(TimeEntry, Ticket, Entry);
            ResolveBcFields(TimeEntry, Ticket, false);
            TimeEntry.Modify(true);
            UpdatedCount += 1;
            exit;
        end;

        TimeEntry.Init();
        TimeEntry."Entry No." := 0;
        TimeEntry."Zammad Entry ID" := ZammadId;
        FillFromZammad(TimeEntry, Ticket, Entry);
        ResolveBcFields(TimeEntry, Ticket, true);
        TimeEntry."Imported At" := CurrentDateTime();
        TimeEntry.Insert(true);
        NewCount += 1;
    end;

    local procedure FillFromZammad(var TimeEntry: Record "KSS Zammad Time Entry"; Ticket: JsonToken; Entry: JsonToken)
    var
        CreatedAt: DateTime;
        AgentId: Integer;
        ArticleId: Integer;
        OrgId: Integer;
        CommentText: Text;
    begin
        TimeEntry."Ticket ID" := ZammadApi.GetInteger(Ticket, 'id');
        TimeEntry."Ticket No." := CopyStr(ZammadApi.GetText(Ticket, 'number'), 1, MaxStrLen(TimeEntry."Ticket No."));
        TimeEntry."Ticket Title" := CopyStr(ZammadApi.GetText(Ticket, 'title'), 1, MaxStrLen(TimeEntry."Ticket Title"));

        OrgId := ZammadApi.GetInteger(Ticket, 'organization_id');
        if OrgId <> 0 then begin
            LoadOrganization(OrgId);
            TimeEntry."Organization Name" := CopyStr(OrgNames.Get(OrgId), 1, MaxStrLen(TimeEntry."Organization Name"));
        end;

        CreatedAt := ZammadApi.GetDateTime(Entry, 'created_at');
        if CreatedAt <> 0DT then
            TimeEntry."Entry Date" := DT2Date(CreatedAt);
        TimeEntry.Validate("Time (Minutes)", ZammadApi.GetDecimal(Entry, 'time_unit'));
        TimeEntry."Activity Type" := CopyStr(GetTypeName(ZammadApi.GetInteger(Entry, 'type_id')), 1, MaxStrLen(TimeEntry."Activity Type"));

        AgentId := ZammadApi.GetInteger(Entry, 'created_by_id');
        if AgentId <> 0 then begin
            LoadUser(AgentId);
            TimeEntry."Agent Name" := CopyStr(UserNames.Get(AgentId), 1, MaxStrLen(TimeEntry."Agent Name"));
            TimeEntry."Agent E-Mail" := CopyStr(UserEmails.Get(AgentId), 1, MaxStrLen(TimeEntry."Agent E-Mail"));
        end;

        ArticleId := ZammadApi.GetInteger(Entry, 'ticket_article_id');
        if ArticleId <> 0 then
            CommentText := GetArticleFirstLine(ArticleId);
        if CommentText = '' then
            CommentText := TimeEntry."Ticket Title";
        TimeEntry.Comment := CopyStr(CommentText, 1, MaxStrLen(TimeEntry.Comment));

        TimeEntry."Zammad Updated At" := ZammadApi.GetDateTime(Entry, 'updated_at');
    end;

    local procedure ResolveBcFields(var TimeEntry: Record "KSS Zammad Time Entry"; Ticket: JsonToken; IsNew: Boolean)
    var
        Customer: Record Customer;
        Job: Record Job;
        OrgId: Integer;
        OrgCustomerNo: Code[20];
        OrgJobNo: Code[20];
        TicketJobTaskNo: Code[20];
        CustomerFound: Boolean;
    begin
        OrgId := ZammadApi.GetInteger(Ticket, 'organization_id');
        if OrgId <> 0 then begin
            OrgCustomerNo := CopyStr(OrgCustomerNos.Get(OrgId), 1, MaxStrLen(OrgCustomerNo));
            OrgJobNo := CopyStr(OrgJobNos.Get(OrgId), 1, MaxStrLen(OrgJobNo));
        end;

        // Debitor: aus der Organisation, sonst über die Zammad-Organisations-ID am Debitor
        CustomerFound := false;
        if OrgCustomerNo <> '' then
            CustomerFound := Customer.Get(OrgCustomerNo);
        if (not CustomerFound) and (OrgId <> 0) then begin
            Customer.Reset();
            Customer.SetRange("KSS Zammad Org. ID", OrgId);
            CustomerFound := Customer.FindFirst();
        end;
        if not CustomerFound then
            Clear(Customer)
        else
            TimeEntry."Customer No." := Customer."No.";

        // Projekt nur setzen, wenn neu oder noch leer (manuelle Korrekturen bleiben erhalten)
        if IsNew or (TimeEntry."Job No." = '') then begin
            if (OrgJobNo = '') and (Customer."KSS Zammad Job No." <> '') then
                OrgJobNo := Customer."KSS Zammad Job No.";
            if (OrgJobNo <> '') and Job.Get(OrgJobNo) then
                TimeEntry."Job No." := Job."No.";
        end;

        if (IsNew or (TimeEntry."Job Task No." = '')) and (TimeEntry."Job No." <> '') then begin
            if Setup."Ticket Job Task Field" <> '' then
                TicketJobTaskNo := CopyStr(ZammadApi.GetText(Ticket, Setup."Ticket Job Task Field"), 1, MaxStrLen(TicketJobTaskNo));
            TimeEntry."Job Task No." := FindJobTask(TimeEntry."Job No.", TicketJobTaskNo);
        end;

        if IsNew or (TimeEntry."Work Type Code" = '') then
            TimeEntry."Work Type Code" := FindWorkType(TimeEntry."Activity Type");

        if (IsNew or (TimeEntry."Resource No." = '')) and not TimeEntry."Resource Manually Set" then
            TimeEntry."Resource No." := FindResource(TimeEntry."Agent E-Mail", TimeEntry."Agent Name");
    end;

    /// <summary>
    /// Ordnet offenen (nicht übertragenen, nicht manuell geänderten) Einträgen die Ressource neu zu,
    /// z. B. nachdem eine Agent-Zuordnung angelegt oder geändert wurde.
    /// </summary>
    procedure ReapplyAgentMapping() Updated: Integer
    var
        TimeEntry: Record "KSS Zammad Time Entry";
        NewResourceNo: Code[20];
    begin
        TimeEntry.SetRange(Transferred, false);
        TimeEntry.SetRange("Resource Manually Set", false);
        if TimeEntry.FindSet(true) then
            repeat
                NewResourceNo := FindResource(TimeEntry."Agent E-Mail", TimeEntry."Agent Name");
                if (NewResourceNo <> '') and (NewResourceNo <> TimeEntry."Resource No.") then begin
                    TimeEntry."Resource No." := NewResourceNo;
                    TimeEntry.Modify();
                    Updated += 1;
                end;
            until TimeEntry.Next() = 0;
    end;

    local procedure FindJobTask(JobNo: Code[20]; PreferredJobTaskNo: Code[20]): Code[20]
    var
        JobTask: Record "Job Task";
    begin
        if PreferredJobTaskNo <> '' then
            if JobTask.Get(JobNo, PreferredJobTaskNo) then
                if JobTask."Job Task Type" = JobTask."Job Task Type"::Posting then
                    exit(JobTask."Job Task No.");

        JobTask.Reset();
        JobTask.SetRange("Job No.", JobNo);
        JobTask.SetRange("KSS Zammad Default", true);
        JobTask.SetRange("Job Task Type", JobTask."Job Task Type"::Posting);
        if JobTask.FindFirst() then
            exit(JobTask."Job Task No.");
        exit('');
    end;

    local procedure FindWorkType(ActivityType: Text): Code[10]
    var
        Mapping: Record "KSS Zammad Activity Mapping";
    begin
        if ActivityType <> '' then
            if Mapping.Get(CopyStr(ActivityType, 1, MaxStrLen(Mapping."Activity Type"))) then
                if Mapping."Work Type Code" <> '' then
                    exit(Mapping."Work Type Code");
        exit(Setup."Default Work Type Code");
    end;

    local procedure FindResource(AgentEmail: Text; AgentName: Text): Code[20]
    var
        Resource: Record Resource;
        AgentMapping: Record "KSS Zammad Agent Mapping";
    begin
        // 1. Agent-Zuordnung (z. B. KI- oder Service-Konto -> Ressource des verantwortlichen Mitarbeiters)
        if AgentEmail <> '' then
            if AgentMapping.Get(CopyStr(LowerCase(AgentEmail.Trim()), 1, MaxStrLen(AgentMapping."Agent E-Mail"))) then
                if AgentMapping."Resource No." <> '' then
                    exit(AgentMapping."Resource No.");
        // 2. E-Mail an der Ressource, 3. Name
        if AgentEmail <> '' then begin
            Resource.SetFilter("KSS Zammad Agent E-Mail", '@' + DelChr(AgentEmail, '=', '&|()*<>='''));
            if Resource.FindFirst() then
                exit(Resource."No.");
        end;
        if AgentName <> '' then begin
            Resource.Reset();
            Resource.SetFilter(Name, '@' + DelChr(AgentName, '=', '&|()*<>='''));
            if Resource.FindFirst() then
                exit(Resource."No.");
        end;
        exit('');
    end;

    // ---------- Zammad-Stammdaten (mit Zwischenspeicher je Lauf) ----------

    local procedure LoadTypeNames()
    var
        Types: JsonToken;
        TypeToken: JsonToken;
    begin
        Clear(TypeNames);
        ZammadApi.GetJson('/api/v1/time_accounting/types', Types);
        if not Types.IsArray() then
            exit;
        foreach TypeToken in Types.AsArray() do
            if not TypeNames.ContainsKey(ZammadApi.GetInteger(TypeToken, 'id')) then
                TypeNames.Add(ZammadApi.GetInteger(TypeToken, 'id'), ZammadApi.GetText(TypeToken, 'name'));
    end;

    local procedure GetTypeName(TypeId: Integer): Text
    begin
        if TypeNames.ContainsKey(TypeId) then
            exit(TypeNames.Get(TypeId));
        exit('');
    end;

    local procedure LoadUser(UserId: Integer)
    var
        User: JsonToken;
        FullName: Text;
    begin
        if UserNames.ContainsKey(UserId) then
            exit;
        ZammadApi.GetJson(StrSubstNo('/api/v1/users/%1', UserId), User);
        FullName := DelChr(ZammadApi.GetText(User, 'firstname') + ' ' + ZammadApi.GetText(User, 'lastname'), '<>', ' ');
        UserNames.Add(UserId, FullName);
        UserEmails.Add(UserId, ZammadApi.GetText(User, 'email'));
    end;

    local procedure LoadOrganization(OrgId: Integer)
    var
        Org: JsonToken;
    begin
        if OrgNames.ContainsKey(OrgId) then
            exit;
        ZammadApi.GetJson(StrSubstNo('/api/v1/organizations/%1', OrgId), Org);
        OrgNames.Add(OrgId, ZammadApi.GetText(Org, 'name'));
        OrgCustomerNos.Add(OrgId, UpperCase(ZammadApi.GetText(Org, Setup."Org. Customer No. Field")));
        OrgJobNos.Add(OrgId, UpperCase(ZammadApi.GetText(Org, Setup."Org. Job No. Field")));
    end;

    local procedure GetArticleFirstLine(ArticleId: Integer): Text
    var
        Article: JsonToken;
        Body: Text;
        Lines: List of [Text];
        Line: Text;
        TrimmedLine: Text;
        Cr: Char;
        Lf: Char;
    begin
        Lf := 10;
        Cr := 13;
        ZammadApi.GetJson(StrSubstNo('/api/v1/ticket_articles/%1', ArticleId), Article);
        Body := ZammadApi.GetText(Article, 'body');
        if ZammadApi.GetText(Article, 'content_type') = 'text/html' then
            Body := HtmlToText(Body);
        Body := Body.Replace(Format(Cr), '');
        Lines := Body.Split(Format(Lf));
        foreach Line in Lines do begin
            TrimmedLine := Line.Trim();
            if TrimmedLine <> '' then
                exit(RemoveDurationSuffix(TrimmedLine));
        end;
        exit('');
    end;

    local procedure RemoveDurationSuffix(Value: Text): Text
    var
        Regex: Codeunit Regex;
    begin
        // Angehängte Dauerangaben wie "(90 Min.)" oder "(1,5 h)" entfernen – die Zeit steht bereits in der Zeitbuchung
        exit(Regex.Replace(Value, '(?i)\s*\(\s*\d+([.,]\d+)?\s*(min\.?|minuten|h|std\.?|stunden)\s*\)\s*$', '').Trim());
    end;

    local procedure HtmlToText(Html: Text): Text
    var
        Regex: Codeunit Regex;
        Result: Text;
        Cr: Char;
        Lf: Char;
    begin
        Lf := 10;
        Cr := 13;
        Result := Html.Replace(Format(Cr), '').Replace(Format(Lf), ' ');
        // Zeilenumbrüche aus Block-Elementen erhalten, übrige Tags entfernen
        Result := Regex.Replace(Result, '(?i)<\s*(br|/p|/div|/li|/tr|/h[1-6])\s*/?>', Format(Lf));
        Result := Regex.Replace(Result, '<[^>]+>', '');
        Result := Result.Replace('&nbsp;', ' ').Replace('&amp;', '&').Replace('&lt;', '<').Replace('&gt;', '>').Replace('&quot;', '"').Replace('&#39;', '''');
        exit(Result);
    end;
}
