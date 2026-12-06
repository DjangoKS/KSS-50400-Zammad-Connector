codeunit 50410 "KSS Zammad API"
{
    // HTTP- und JSON-Hilfsfunktionen für die Zammad-REST-API (Authentifizierung per API-Token).

    var
        Setup: Record "KSS Zammad Setup";
        SetupRead: Boolean;
        RequestFailedErr: Label 'Zammad-Aufruf %1 %2 fehlgeschlagen: HTTP %3 %4\%5', Comment = '%1 = Methode, %2 = Pfad, %3 = Statuscode, %4 = Grund, %5 = Antwort';
        ConnectFailedErr: Label 'Zammad ist unter %1 nicht erreichbar.\\Ursache: %2\\Mögliche Gründe: Zammad ist aus dem Internet nicht erreichbar (BC Online ruft aus dem Microsoft-Rechenzentrum auf), oder in einer Sandbox ist „HttpClient-Anforderungen zulassen“ für die Erweiterung nicht aktiviert.', Comment = '%1 = URL, %2 = technische Fehlermeldung';
        NotEnabledErr: Label 'Die Zammad-Anbindung ist nicht aktiviert (Zammad-Einrichtung).';

    local procedure ReadSetup()
    begin
        if SetupRead then
            exit;
        Setup.GetSetup();
        Setup.TestField("Base URL");
        if not Setup.Enabled then
            Error(NotEnabledErr);
        SetupRead := true;
    end;

    procedure GetJson(Path: Text; var Result: JsonToken)
    var
        ResponseText: Text;
    begin
        Send('GET', Path, '', ResponseText, true);
        Result.ReadFrom(ResponseText);
    end;

    procedure PostJson(Path: Text; Body: JsonObject; var Result: JsonToken; var StatusCode: Integer): Boolean
    begin
        exit(SendJson('POST', Path, Body, Result, StatusCode));
    end;

    procedure PutJson(Path: Text; Body: JsonObject; var Result: JsonToken; var StatusCode: Integer): Boolean
    begin
        exit(SendJson('PUT', Path, Body, Result, StatusCode));
    end;

    local procedure SendJson(Method: Text; Path: Text; Body: JsonObject; var Result: JsonToken; var StatusCode: Integer): Boolean
    var
        BodyText: Text;
        ResponseText: Text;
    begin
        Body.WriteTo(BodyText);
        StatusCode := Send(Method, Path, BodyText, ResponseText, false);
        if ResponseText <> '' then
            if not Result.ReadFrom(ResponseText) then
                Clear(Result);
        exit(StatusCode in [200, 201]);
    end;

    [NonDebuggable]
    local procedure Send(Method: Text; Path: Text; BodyText: Text; var ResponseText: Text; ErrorOnFailure: Boolean): Integer
    var
        Client: HttpClient;
        Request: HttpRequestMessage;
        Response: HttpResponseMessage;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        RequestHeaders: HttpHeaders;
        Url: Text;
    begin
        ReadSetup();
        Url := Setup."Base URL" + Path;
        Request.Method := Method;
        Request.SetRequestUri(Url);
        Request.GetHeaders(RequestHeaders);
        RequestHeaders.Add('Authorization', SecretStrSubstNo('Token token=%1', Setup.GetToken()));
        RequestHeaders.Add('Accept', 'application/json');

        if BodyText <> '' then begin
            Content.WriteFrom(BodyText);
            Content.GetHeaders(ContentHeaders);
            if ContentHeaders.Contains('Content-Type') then
                ContentHeaders.Remove('Content-Type');
            ContentHeaders.Add('Content-Type', 'application/json');
            Request.Content := Content;
        end;

        Client.Timeout := 60000;
        if not Client.Send(Request, Response) then
            Error(ConnectFailedErr, Setup."Base URL", GetLastErrorText());

        Response.Content.ReadAs(ResponseText);
        if ErrorOnFailure and not Response.IsSuccessStatusCode() then
            Error(RequestFailedErr, Method, Path, Response.HttpStatusCode(), Response.ReasonPhrase(), CopyStr(ResponseText, 1, 500));
        exit(Response.HttpStatusCode());
    end;

    procedure TestConnection(): Text
    var
        Me: JsonToken;
    begin
        GetJson('/api/v1/users/me', Me);
        exit(StrSubstNo('%1 %2 (%3)', GetText(Me, 'firstname'), GetText(Me, 'lastname'), GetText(Me, 'email')));
    end;

    // ---------- JSON-Helfer (null-sicher) ----------

    procedure GetText(Token: JsonToken; Name: Text): Text
    var
        Value: JsonToken;
    begin
        if not Token.IsObject() then
            exit('');
        if not Token.AsObject().Get(Name, Value) then
            exit('');
        if not Value.IsValue() then
            exit('');
        if Value.AsValue().IsNull() or Value.AsValue().IsUndefined() then
            exit('');
        exit(Value.AsValue().AsText());
    end;

    procedure GetInteger(Token: JsonToken; Name: Text): Integer
    var
        Result: Integer;
    begin
        if Evaluate(Result, GetText(Token, Name)) then
            exit(Result);
        exit(0);
    end;

    procedure GetDecimal(Token: JsonToken; Name: Text): Decimal
    var
        Result: Decimal;
        TextValue: Text;
    begin
        // Zammad liefert time_unit als Zeichenkette mit Punkt, z. B. "15.0"
        TextValue := GetText(Token, Name);
        if Evaluate(Result, TextValue, 9) then
            exit(Result);
        exit(0);
    end;

    procedure GetDateTime(Token: JsonToken; Name: Text): DateTime
    var
        Result: DateTime;
    begin
        if Evaluate(Result, GetText(Token, Name), 9) then
            exit(Result);
        exit(0DT);
    end;

    procedure IsArray(Token: JsonToken): Boolean
    begin
        exit(Token.IsArray());
    end;
}
