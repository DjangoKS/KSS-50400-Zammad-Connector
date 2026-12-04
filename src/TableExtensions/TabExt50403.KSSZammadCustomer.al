tableextension 50403 "KSS Zammad Customer" extends Customer
{
    fields
    {
        field(50400; "KSS Zammad Sync"; Boolean)
        {
            Caption = 'In Zammad anlegen';
            ToolTip = 'Nur Debitoren mit diesem Häkchen werden als Organisation (inkl. Kontaktpersonen mit E-Mail) nach Zammad übertragen.';
            DataClassification = CustomerContent;
        }
        field(50401; "KSS Zammad Job No."; Code[20])
        {
            Caption = 'Zammad-Standardprojekt';
            ToolTip = 'Projekt, auf das Zeiten aus Zammad-Tickets dieses Kunden gebucht werden.';
            DataClassification = CustomerContent;
            TableRelation = Job where(Blocked = const(" "));
        }
        field(50402; "KSS Zammad Shared Org."; Boolean)
        {
            Caption = 'Tickets für alle Ansprechpartner sichtbar';
            ToolTip = 'Wenn aktiviert, sehen alle Ansprechpartner des Kunden im Zammad-Kundenportal die Tickets ihrer Firma, sonst nur ihre eigenen.';
            DataClassification = CustomerContent;
            InitValue = true;
        }
        field(50403; "KSS Zammad Org. ID"; Integer)
        {
            Caption = 'Zammad-Organisations-ID';
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(50404; "KSS Zammad Last Sync"; DateTime)
        {
            Caption = 'Letzter Zammad-Sync';
            DataClassification = SystemMetadata;
            Editable = false;
        }
    }
}
