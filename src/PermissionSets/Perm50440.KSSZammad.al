permissionset 50440 "KSS ZAMMAD"
{
    Caption = 'KSS Zammad-Anbindung';
    Assignable = true;

    Permissions =
        tabledata "KSS Zammad Setup" = RIMD,
        tabledata "KSS Zammad Time Entry" = RIMD,
        tabledata "KSS Zammad Activity Mapping" = RIMD,
        tabledata "KSS Zammad Agent Mapping" = RIMD,
        table "KSS Zammad Agent Mapping" = X,
        page "KSS Zammad Agent Mappings" = X,
        table "KSS Zammad Setup" = X,
        table "KSS Zammad Time Entry" = X,
        table "KSS Zammad Activity Mapping" = X,
        codeunit "KSS Zammad API" = X,
        codeunit "KSS Zammad Import" = X,
        codeunit "KSS Zammad Customer Sync" = X,
        codeunit "KSS Zammad Time Sheet Mgt." = X,
        page "KSS Zammad Setup" = X,
        page "KSS Zammad Time Entries" = X,
        page "KSS Zammad Activity Mappings" = X,
        page "KSS Zammad Token Dialog" = X;
}
