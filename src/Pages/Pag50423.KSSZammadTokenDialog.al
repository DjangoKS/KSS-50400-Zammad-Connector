page 50423 "KSS Zammad Token Dialog"
{
    Caption = 'Zammad-API-Token festlegen';
    PageType = StandardDialog;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Token; TokenValue)
            {
                ApplicationArea = All;
                Caption = 'API-Token';
                ToolTip = 'Token des Zammad-Benutzers für die Schnittstelle. Leer lassen und mit OK bestätigen, um das gespeicherte Token zu löschen.';
                ExtendedDatatype = Masked;
            }
        }
    }

    var
        [NonDebuggable]
        TokenValue: Text;

    [NonDebuggable]
    procedure GetToken(): Text
    begin
        exit(TokenValue);
    end;
}
