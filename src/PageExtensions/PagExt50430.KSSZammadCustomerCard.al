pageextension 50430 "KSS Zammad Customer Card" extends "Customer Card"
{
    layout
    {
        addlast(Content)
        {
            group(KSSZammad)
            {
                Caption = 'Zammad';

                field("KSS Zammad Sync"; Rec."KSS Zammad Sync")
                {
                    ApplicationArea = All;
                }
                field("KSS Zammad Job No."; Rec."KSS Zammad Job No.")
                {
                    ApplicationArea = All;
                }
                field("KSS Zammad Shared Org."; Rec."KSS Zammad Shared Org.")
                {
                    ApplicationArea = All;
                }
                field("KSS Zammad Org. ID"; Rec."KSS Zammad Org. ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'ID der Organisation in Zammad (wird beim Sync gesetzt).';
                }
                field("KSS Zammad Last Sync"; Rec."KSS Zammad Last Sync")
                {
                    ApplicationArea = All;
                    ToolTip = 'Zeitpunkt der letzten Übertragung nach Zammad.';
                }
            }
        }
    }

    actions
    {
        addlast(Processing)
        {
            action(KSSZammadSync)
            {
                ApplicationArea = All;
                Caption = 'Mit Zammad synchronisieren';
                ToolTip = 'Überträgt diesen Debitor als Organisation samt Kontaktpersonen (mit E-Mail) nach Zammad.';
                Image = Refresh;
                Enabled = Rec."KSS Zammad Sync";

                trigger OnAction()
                var
                    CustomerSync: Codeunit "KSS Zammad Customer Sync";
                begin
                    CurrPage.SaveRecord();
                    CustomerSync.SyncCustomer(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
