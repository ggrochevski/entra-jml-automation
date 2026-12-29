function Get-AvailableUpn {
    <#
    .SYNOPSIS
    Returns the first free UPN for a prefix, adding a number on collision.
    .PARAMETER Prefix
    UPN prefix from ConvertTo-UpnPrefix, for example john.smith.
    .PARAMETER Domain
    UPN domain. Defaults to the JML_UPN_DOMAIN environment variable.
    .EXAMPLE
    Get-AvailableUpn -Prefix 'john.smith'
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Prefix,
        [string]$Domain = $env:JML_UPN_DOMAIN
    )

    if (-not $Domain) { throw 'Missing environment variable: JML_UPN_DOMAIN' }

    foreach ($n in 1..99) {
        $suffix = if ($n -eq 1) { '' } else { $n }
        $upn = "${Prefix}${suffix}@${Domain}"
        $taken = Get-MgUser -Filter "userPrincipalName eq '$upn'" -Property id -ErrorAction Stop
        if (-not $taken) {
            return [pscustomobject]@{ Upn = $upn; HadCollision = ($n -gt 1) }
        }
    }
    throw "No free UPN found for prefix '$Prefix'"
}