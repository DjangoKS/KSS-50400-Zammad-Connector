codeunit 50412 "KSS Zammad Customer Sync"
{
    // Überträgt Debitoren mit "In Zammad anlegen" als Organisationen nach Zammad
    // und legt deren Kontaktpersonen (mit E-Mail) als Zammad-Kunden an.
    // Richtung ausschließlich BC -> Zammad. Kann als Aufgabenwarteschlangenposten laufen (OnRun).

    trigger OnRun()
    begin
        SyncAllCustomers(false);
    end;

    var
        Setup: Record "KSS Zammad Setup";
        ZammadApi: Codeunit "KSS Zammad API";
        OrgIdsByName: Dictionary of [Text, Integer];
        OrgIdsByCustomerNo: Dictionary of [Text, Integer];
        OrgsLoaded: Boolean;
        UserIdsByEmail: Dictionary of [Text, Integer];
        UsersLoaded: Boolean;
        OrgCount: Integer;
        UserCreatedCount: Integer;
        UserUpdatedCount: Integer;
        FailedCount: Integer;
        ErrorLog: TextBuilder;

    procedure SyncAllCustomers(ShowResult: Boolean)
    var
        Customer: Record Customer;
    begin
        Setup.GetSetup();
        Customer.SetRange("KSS Zammad Sync", true);
        if Customer.FindSet(true) then
            repeat
                SyncOneCustomer(Customer);
            until Customer.Next() = 0;

        Setup.Get();
        Setup."Last Customer Sync" := CurrentDateTime();
        Setup.Modify();

        if ShowResult then
            ShowSummary();
    end;

    procedure SyncCustomer(var Customer: Record Customer)
    var
        NotMarkedErr: Label 'Debitor %1 ist nicht für Zammad markiert („In Zammad anlegen“).', Comment = '%1 = Debitorennr.';
    begin
        if not Customer."KSS Zammad Sync" then
            Error(NotMarkedErr, Customer."No.");
        Setup.GetSetup();
        SyncOneCustomer(Customer);
        ShowSummary();
    end;

    local procedure ShowSummary()
    var
        ResultMsg: Label 'Zammad-Sync abgeschlossen: %1 Organisation(en), %2 Kontakt(e) angelegt, %3 aktualisiert, %4 Fehler.', Comment = '%1 = Organisationen, %2 = angelegt, %3 = aktualisiert, %4 = Fehler';
        ErrorsMsg: Label '\\Fehler:\%1', Comment = '%1 = Fehlerliste';
    begin
        if FailedCount = 0 then
            Message(ResultMsg, OrgCount, UserCreatedCount, UserUpdatedCount, FailedCount)
        else
            Message(ResultMsg + ErrorsMsg, OrgCount, UserCreatedCount, UserUpdatedCount, FailedCount, ErrorLog.ToText());
    end;

    local procedure SyncOneCustomer(var Customer: Record Customer)
    var
        OrgId: Integer;
    begin
        OrgId := UpsertOrganization(Customer);
        if OrgId = 0 then
            exit;
        OrgCount += 1;

        Customer."KSS Zammad Org. ID" := OrgId;
        Customer."KSS Zammad Last Sync" := CurrentDateTime();
        Customer.Modify();

        SyncContactPersons(Customer, OrgId);
    end;

    local procedure UpsertOrganization(Customer: Record Customer): Integer
    var
        Body: JsonObject;
        Result: JsonToken;
        StatusCode: Integer;
        OrgId: Integer;
        NoteTxt: Label 'BC-Debitor %1 (wird aus Business Central gepflegt)', Comment = '%1 = Debitorennr.';
    begin
        Body.Add('name', Customer.Name);
        Body.Add('active', true);
        Body.Add('shared', Customer."KSS Zammad Shared Org.");
        Body.Add('note', StrSubstNo(NoteTxt, Customer."No."));
        if Setup."Org. Customer No. Field" <> '' then
            Body.Add(Setup."Org. Customer No. Field", Customer."No.");
        if Setup."Org. Job No. Field" <> '' then
            Body.Add(Setup."Org. Job No. Field", Customer."KSS Zammad Job No.");

        OrgId := Customer."KSS Zammad Org. ID";
        if OrgId = 0 then
            OrgId := FindExistingOrganization(Customer);

        if OrgId <> 0 then begin
            if ZammadApi.PutJson(StrSubstNo('/api/v1/organizations/%1', OrgId), Body, Result, StatusCode) then
                exit(OrgId);
            if StatusCode <> 404 then begin
                LogError(Customer."No.", StatusCode, Result);
                exit(0);
            end;
            // Organisation wurde in Zammad gelöscht -> neu anlegen
        end;

        if ZammadApi.PostJson('/api/v1/organizations', Body, Result, StatusCode) then
            exit(ZammadApi.GetInteger(Result, 'id'));

        LogError(Customer."No.", StatusCode, Result);
        exit(0);
    end;

    local procedure FindExistingOrganization(Customer: Record Customer): Integer
    begin
        LoadOrganizations();
        if OrgIdsByCustomerNo.ContainsKey(UpperCase(Customer."No.")) then
            exit(OrgIdsByCustomerNo.Get(UpperCase(Customer."No.")));
        if OrgIdsByName.ContainsKey(LowerCase(Customer.Name)) then
            exit(OrgIdsByName.Get(LowerCase(Customer.Name)));
        exit(0);
    end;

    local procedure LoadOrganizations()
    var
        Orgs: JsonToken;
        Org: JsonToken;
        PageNo: Integer;
        OrgName: Text;
        CustomerNo: Text;
    begin
        if OrgsLoaded then
            exit;
        PageNo := 1;
        repeat
            ZammadApi.GetJson(StrSubstNo('/api/v1/organizations?page=%1&per_page=100', PageNo), Orgs);
            if not Orgs.IsArray() then
                break;
            foreach Org in Orgs.AsArray() do begin
                OrgName := LowerCase(ZammadApi.GetText(Org, 'name'));
                if (OrgName <> '') and not OrgIdsByName.ContainsKey(OrgName) then
                    OrgIdsByName.Add(OrgName, ZammadApi.GetInteger(Org, 'id'));
                if Setup."Org. Customer No. Field" <> '' then begin
                    CustomerNo := UpperCase(ZammadApi.GetText(Org, Setup."Org. Customer No. Field"));
                    if (CustomerNo <> '') and not OrgIdsByCustomerNo.ContainsKey(CustomerNo) then
                        OrgIdsByCustomerNo.Add(CustomerNo, ZammadApi.GetInteger(Org, 'id'));
                end;
            end;
            PageNo += 1;
        until Orgs.AsArray().Count() < 100;
        OrgsLoaded := true;
    end;

    local procedure SyncContactPersons(Customer: Record Customer; OrgId: Integer)
    var
        ContactBusinessRelation: Record "Contact Business Relation";
        Contact: Record Contact;
    begin
        ContactBusinessRelation.SetRange("Link to Table", ContactBusinessRelation."Link to Table"::Customer);
        ContactBusinessRelation.SetRange("No.", Customer."No.");
        if not ContactBusinessRelation.FindFirst() then
            exit;

        Contact.SetRange("Company No.", ContactBusinessRelation."Contact No.");
        Contact.SetRange(Type, Contact.Type::Person);
        Contact.SetFilter("E-Mail", '<>%1', '');
        if Contact.FindSet() then
            repeat
                UpsertCustomerUser(Contact, OrgId, Customer."No.");
            until Contact.Next() = 0;
    end;

    local procedure UpsertCustomerUser(Contact: Record Contact; OrgId: Integer; CustomerNo: Code[20])
    var
        Body: JsonObject;
        Roles: JsonArray;
        Result: JsonToken;
        StatusCode: Integer;
        UserId: Integer;
        FirstName: Text;
        LastName: Text;
    begin
        UserId := FindUserByEmail(Contact."E-Mail");

        if UserId <> 0 then begin
            // Bestehenden Benutzer nur der Organisation zuordnen; Rollen und Name werden nicht verändert
            Body.Add('organization_id', OrgId);
            if ZammadApi.PutJson(StrSubstNo('/api/v1/users/%1', UserId), Body, Result, StatusCode) then
                UserUpdatedCount += 1
            else
                LogError(CustomerNo + ' / ' + Contact."E-Mail", StatusCode, Result);
            exit;
        end;

        FirstName := Contact."First Name";
        LastName := Contact.Surname;
        if (FirstName = '') and (LastName = '') then
            LastName := Contact.Name;

        Body.Add('firstname', FirstName);
        Body.Add('lastname', LastName);
        Body.Add('email', Contact."E-Mail");
        if Contact."Phone No." <> '' then
            Body.Add('phone', Contact."Phone No.");
        if Contact."Mobile Phone No." <> '' then
            Body.Add('mobile', Contact."Mobile Phone No.");
        Body.Add('organization_id', OrgId);
        Roles.Add('Customer');
        Body.Add('roles', Roles);
        Body.Add('note', StrSubstNo('BC-Kontakt %1', Contact."No."));

        if ZammadApi.PostJson('/api/v1/users', Body, Result, StatusCode) then begin
            UserCreatedCount += 1;
            if not UserIdsByEmail.ContainsKey(LowerCase(Contact."E-Mail")) then
                UserIdsByEmail.Add(LowerCase(Contact."E-Mail"), ZammadApi.GetInteger(Result, 'id'));
        end else
            LogError(CustomerNo + ' / ' + Contact."E-Mail", StatusCode, Result);
    end;

    local procedure FindUserByEmail(Email: Text): Integer
    begin
        // Keine Volltextsuche verwenden: ohne Elasticsearch liefert /users/search keine Treffer.
        // Stattdessen alle Benutzer einmal je Lauf laden und lokal nach E-Mail suchen.
        LoadUsers();
        if UserIdsByEmail.ContainsKey(LowerCase(Email)) then
            exit(UserIdsByEmail.Get(LowerCase(Email)));
        exit(0);
    end;

    local procedure LoadUsers()
    var
        Users: JsonToken;
        User: JsonToken;
        PageNo: Integer;
        Email: Text;
    begin
        if UsersLoaded then
            exit;
        PageNo := 1;
        repeat
            ZammadApi.GetJson(StrSubstNo('/api/v1/users?page=%1&per_page=100', PageNo), Users);
            if not Users.IsArray() then
                break;
            foreach User in Users.AsArray() do begin
                Email := LowerCase(ZammadApi.GetText(User, 'email'));
                if (Email <> '') and not UserIdsByEmail.ContainsKey(Email) then
                    UserIdsByEmail.Add(Email, ZammadApi.GetInteger(User, 'id'));
            end;
            PageNo += 1;
        until Users.AsArray().Count() < 100;
        UsersLoaded := true;
    end;

    local procedure LogError(Context: Text; StatusCode: Integer; Result: JsonToken)
    var
        ErrorText: Text;
    begin
        FailedCount += 1;
        ErrorText := ZammadApi.GetText(Result, 'error_human');
        if ErrorText = '' then
            ErrorText := ZammadApi.GetText(Result, 'error');
        ErrorLog.AppendLine(StrSubstNo('%1: HTTP %2 %3', Context, StatusCode, ErrorText));
    end;
}
