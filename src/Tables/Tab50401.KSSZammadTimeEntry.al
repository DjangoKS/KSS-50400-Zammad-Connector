table 50401 "KSS Zammad Time Entry"
{
    Caption = 'Zammad-Zeiteintrag';
    DataClassification = CustomerContent;
    DrillDownPageId = "KSS Zammad Time Entries";
    LookupPageId = "KSS Zammad Time Entries";

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Lfd. Nr.';
            AutoIncrement = true;
            Editable = false;
        }
        field(10; "Zammad Entry ID"; Integer)
        {
            Caption = 'Zammad-ID';
            Editable = false;
        }
        field(11; "Ticket ID"; Integer)
        {
            Caption = 'Ticket-ID';
            Editable = false;
        }
        field(12; "Ticket No."; Code[30])
        {
            Caption = 'Ticketnr.';
            Editable = false;
        }
        field(13; "Ticket Title"; Text[250])
        {
            Caption = 'Tickettitel';
            Editable = false;
        }
        field(14; "Organization Name"; Text[150])
        {
            Caption = 'Organisation';
            Editable = false;
        }
        field(15; "Customer No."; Code[20])
        {
            Caption = 'Debitorennr.';
            TableRelation = Customer;
        }
        field(20; "Entry Date"; Date)
        {
            Caption = 'Datum';
        }
        field(21; "Time (Minutes)"; Decimal)
        {
            Caption = 'Zeit (Minuten)';
            DecimalPlaces = 0 : 2;

            trigger OnValidate()
            begin
                "Time (Hours)" := Round("Time (Minutes)" / 60, 0.00001);
            end;
        }
        field(22; "Time (Hours)"; Decimal)
        {
            Caption = 'Zeit (Stunden)';
            DecimalPlaces = 0 : 2;
            Editable = false;
        }
        field(23; "Activity Type"; Text[50])
        {
            Caption = 'Tätigkeitsart';
            Editable = false;
        }
        field(24; Comment; Text[250])
        {
            Caption = 'Kommentar';
        }
        field(25; "Agent Name"; Text[100])
        {
            Caption = 'Agent';
            Editable = false;
        }
        field(26; "Agent E-Mail"; Text[80])
        {
            Caption = 'Agent E-Mail';
            Editable = false;
        }
        field(30; "Job No."; Code[20])
        {
            Caption = 'Projektnr.';
            TableRelation = Job;

            trigger OnValidate()
            begin
                if "Job No." <> xRec."Job No." then
                    "Job Task No." := '';
            end;
        }
        field(31; "Job Task No."; Code[20])
        {
            Caption = 'Projektaufgabennr.';
            TableRelation = "Job Task"."Job Task No." where("Job No." = field("Job No."), "Job Task Type" = const(Posting));
        }
        field(32; "Work Type Code"; Code[10])
        {
            Caption = 'Arbeitstypcode';
            TableRelation = "Work Type";
        }
        field(33; "Resource No."; Code[20])
        {
            Caption = 'Ressourcennr.';
            TableRelation = Resource;

            trigger OnValidate()
            begin
                if "Resource No." <> xRec."Resource No." then
                    "Resource Manually Set" := "Resource No." <> '';
            end;
        }
        field(36; "Resource Manually Set"; Boolean)
        {
            Caption = 'Ressource manuell geändert';
            ToolTip = 'Die Ressource wurde in BC von Hand zugewiesen und wird von Import und Agent-Zuordnung nicht mehr überschrieben.';
            Editable = false;
        }
        field(37; "Resource Name"; Text[100])
        {
            Caption = 'Ressourcenname';
            FieldClass = FlowField;
            CalcFormula = lookup(Resource.Name where("No." = field("Resource No.")));
            Editable = false;
        }
        field(34; "Job Description"; Text[100])
        {
            Caption = 'Projektbeschreibung';
            FieldClass = FlowField;
            CalcFormula = lookup(Job.Description where("No." = field("Job No.")));
            Editable = false;
        }
        field(35; "Job Task Description"; Text[100])
        {
            Caption = 'Projektaufgabenbeschreibung';
            FieldClass = FlowField;
            CalcFormula = lookup("Job Task".Description where("Job No." = field("Job No."), "Job Task No." = field("Job Task No.")));
            Editable = false;
        }
        field(40; Transferred; Boolean)
        {
            Caption = 'Übertragen';
            Editable = false;
        }
        field(41; "Time Sheet No."; Code[20])
        {
            Caption = 'Arbeitszeitnachweisnr.';
            TableRelation = "Time Sheet Header";
            Editable = false;
        }
        field(42; "Time Sheet Line No."; Integer)
        {
            Caption = 'Arbeitszeitnachweis-Zeilennr.';
            Editable = false;
        }
        field(43; "Transferred At"; DateTime)
        {
            Caption = 'Übertragen am';
            Editable = false;
        }
        field(44; "Changed in Zammad"; Boolean)
        {
            Caption = 'In Zammad geändert';
            ToolTip = 'Der Eintrag wurde in Zammad nach der Übertragung nach BC geändert. Bitte prüfen.';
            Editable = false;
        }
        field(50; "Zammad Updated At"; DateTime)
        {
            Caption = 'In Zammad geändert am';
            Editable = false;
        }
        field(51; "Imported At"; DateTime)
        {
            Caption = 'Importiert am';
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(ZammadId; "Zammad Entry ID")
        {
        }
        key(Ticket; "Ticket No.")
        {
        }
        key(DateKey; "Entry Date")
        {
        }
        key(TimeSheet; "Time Sheet No.", "Time Sheet Line No.")
        {
        }
    }

    trigger OnDelete()
    var
        CannotDeleteErr: Label 'Der Eintrag wurde bereits in den Arbeitszeitnachweis %1 übertragen. Bitte zuerst den Arbeitszeitnachweis bzw. die Zeile löschen.', Comment = '%1 = Arbeitszeitnachweisnr.';
    begin
        if Transferred then
            Error(CannotDeleteErr, "Time Sheet No.");
    end;

    procedure IsReadyForTransfer(): Boolean
    begin
        exit((not Transferred) and ("Job No." <> '') and ("Job Task No." <> '') and ("Resource No." <> '') and ("Entry Date" <> 0D) and ("Time (Hours)" > 0));
    end;
}
