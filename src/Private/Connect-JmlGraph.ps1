function Connect-JmlGraph {
    <#
    .SYNOPSIS
    Connects to Microsoft Graph as the jml-automation app using its certificate.
    .DESCRIPTION
    Reads JML_TENANT_ID, JML_CLIENT_ID and JML_CERT_THUMBPRINT from environment variables.
    Stops if any is missing or if the session is not AppOnly.
    .EXAMPLE
    Connect-JmlGraph -Verbose
    #>
    [CmdletBinding()]
    param()

    $missing = 'JML_TENANT_ID', 'JML_CLIENT_ID', 'JML_CERT_THUMBPRINT' |
        Where-Object { -not [Environment]::GetEnvironmentVariable($_) }
    if ($missing) { throw "Missing environment variables: $($missing -join ', ')" }

    Connect-MgGraph -TenantId $env:JML_TENANT_ID -ClientId $env:JML_CLIENT_ID `
        -CertificateThumbprint $env:JML_CERT_THUMBPRINT -NoWelcome -ErrorAction Stop

    $ctx = Get-MgContext
    if ($ctx.AuthType -ne 'AppOnly') { throw "Expected AppOnly auth, got $($ctx.AuthType)" }
    Write-Verbose "Connected as $($ctx.AppName) with $($ctx.Scopes.Count) scopes"
}