table 50402 "KSS Zammad Activity Mapping"
{
    Caption = 'Zammad-Tätigkeitsart-Zuordnung';
    DataClassification = CustomerContent;
    DrillDownPageId = "KSS Zammad Activity Mappings";
    LookupPageId = "KSS Zammad Activity Mappings";

    fields
    {
        field(1; "Activity Type"; Text[50])
        {
            Caption = 'Tätigkeitsart (Zammad)';
            ToolTip = 'Name der Tätigkeitsart genau so, wie er in Zammad angelegt ist.';
            NotBlank = true;
        }
        field(2; "Work Type Code"; Code[10])
        {
            Caption = 'Arbeitstypcode';
            TableRelation = "Work Type";
        }
        field(10; "Work Type Description"; Text[100])
        {
            Caption = 'Arbeitstypbeschreibung';
            FieldClass = FlowField;
            CalcFormula = lookup("Work Type".Description where(Code = field("Work Type Code")));
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Activity Type")
        {
            Clustered = true;
        }
    }
}
