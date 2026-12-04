pageextension 50431 "KSS Zammad Job Task Lines" extends "Job Task Lines Subform"
{
    layout
    {
        addafter(Description)
        {
            field("KSS Zammad Default"; Rec."KSS Zammad Default")
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    // Andere Zeilen desselben Projekts wurden ggf. zurückgesetzt
                    CurrPage.Update(true);
                end;
            }
        }
    }
}
