tableextension 50404 "KSS Zammad Job Task" extends "Job Task"
{
    fields
    {
        field(50400; "KSS Zammad Default"; Boolean)
        {
            Caption = 'Zammad-Standard';
            ToolTip = 'Auf diese Projektaufgabe werden Zeiten aus Zammad gebucht, sofern am Ticket keine andere Aufgabe angegeben ist. Pro Projekt kann nur eine Aufgabe markiert sein.';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                OtherJobTask: Record "Job Task";
                PostingOnlyErr: Label 'Nur Projektaufgaben vom Typ „Buchen“ können als Zammad-Standard markiert werden.';
            begin
                if not "KSS Zammad Default" then
                    exit;
                if "Job Task Type" <> "Job Task Type"::Posting then
                    Error(PostingOnlyErr);
                OtherJobTask.SetRange("Job No.", "Job No.");
                OtherJobTask.SetFilter("Job Task No.", '<>%1', "Job Task No.");
                OtherJobTask.SetRange("KSS Zammad Default", true);
                OtherJobTask.ModifyAll("KSS Zammad Default", false);
            end;
        }
    }
}
