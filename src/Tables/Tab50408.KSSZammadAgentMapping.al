table 50408 "KSS Zammad Agent Mapping"
{
    Caption = 'Zammad-Agent-Zuordnung';
    DataClassification = CustomerContent;
    DrillDownPageId = "KSS Zammad Agent Mappings";
    LookupPageId = "KSS Zammad Agent Mappings";

    fields
    {
        field(1; "Agent E-Mail"; Text[80])
        {
            Caption = 'Agent E-Mail (Zammad)';
            ToolTip = 'E-Mail-Adresse des Agents in Zammad, z. B. eines KI- oder Service-Kontos, das Zeiten im Auftrag erfasst.';
            NotBlank = true;

            trigger OnValidate()
            begin
                "Agent E-Mail" := CopyStr(LowerCase("Agent E-Mail").Trim(), 1, MaxStrLen("Agent E-Mail"));
            end;
        }
        field(2; "Resource No."; Code[20])
        {
            Caption = 'Ressourcennr.';
            ToolTip = 'Ressource, der die Zeiten dieses Agents in BC zugeordnet werden.';
            TableRelation = Resource;
        }
        field(3; Description; Text[100])
        {
            Caption = 'Beschreibung';
        }
        field(10; "Resource Name"; Text[100])
        {
            Caption = 'Ressourcenname';
            FieldClass = FlowField;
            CalcFormula = lookup(Resource.Name where("No." = field("Resource No.")));
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Agent E-Mail")
        {
            Clustered = true;
        }
    }
}
