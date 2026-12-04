pageextension 50432 "KSS Zammad Resource Card" extends "Resource Card"
{
    layout
    {
        addlast(General)
        {
            field("KSS Zammad Agent E-Mail"; Rec."KSS Zammad Agent E-Mail")
            {
                ApplicationArea = All;
            }
        }
    }
}
