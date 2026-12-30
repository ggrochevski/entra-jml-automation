function New-JmlUser {
    <#
    .SYNOPSIS
    Creates one Entra user from a desired state. Does not add groups, licenses or a manager.
    .DESCRIPTION
    Check with Get-JmlUser first: this function always creates.
    The temporary password goes only to a git-ignored file and is never returned.
    .PARAMETER DesiredState
    One object from Get-DesiredState.
    .PARAMETER SecretsPath
    Git-ignored CSV for temporary passwords. Delete it after testing.
    .EXAMPLE
    New-JmlUser -DesiredState $state -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)] [pscustomobject]$DesiredState,
        [string]$SecretsPath = "$PSScriptRoot/../../out/temp-passwords.csv"
    )

    $free     = Get-AvailableUpn -Prefix $DesiredState.UpnPrefix
    $nickname = $free.Upn.Split('@')[0]

    if (-not $PSCmdlet.ShouldProcess("$($DesiredState.EmployeeId) as $nickname", 'Create Entra user')) { return }

    $password = Get-TemporaryPassword
    $body = @{
        accountEnabled    = $DesiredState.AccountEnabled
        userPrincipalName = $free.Upn
        mailNickname      = $nickname
        displayName       = $DesiredState.DisplayName
        givenName         = $DesiredState.GivenName
        surname           = $DesiredState.Surname
        employeeId        = $DesiredState.EmployeeId
        department        = $DesiredState.Department
        jobTitle          = $DesiredState.JobTitle
        usageLocation     = $DesiredState.UsageLocation
        passwordProfile   = @{
            password                      = $password
            forceChangePasswordNextSignIn = $true
        }
    }
    $user = New-MgUser -BodyParameter $body -ErrorAction Stop

    [pscustomobject]@{ EmployeeId = $DesiredState.EmployeeId; Upn = $free.Upn; Password = $password } |
        Export-Csv -Path $SecretsPath -Append

    [pscustomobject]@{ Id = $user.Id; Upn = $free.Upn; HadCollision = $free.HadCollision }
}