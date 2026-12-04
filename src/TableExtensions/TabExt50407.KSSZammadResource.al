tableextension 50407 "KSS Zammad Resource" extends Resource
{
    fields
    {
        field(50400; "KSS Zammad Agent E-Mail"; Text[80])
        {
            Caption = 'Zammad-Agent E-Mail';
            ToolTip = 'E-Mail-Adresse des Agenten in Zammad. Darüber werden Zeiten der Ressource zugeordnet (sonst über den Namen).';
            DataClassification = EndUserIdentifiableInformation;
            ExtendedDatatype = EMail;
        }
    }
}
