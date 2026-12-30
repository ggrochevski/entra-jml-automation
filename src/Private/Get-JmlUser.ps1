function Get-JmlUser {
    <#
    .SYNOPSIS
    Finds one Entra user by EmployeeId. Returns nothing when the user does not exist.
    .DESCRIPTION
    Graph errors stop the function, so a failed lookup is never mistaken for "not found".
    Throws if more than one user has the same EmployeeId.
    .PARAMETER EmployeeId
    HR employee ID in the format E0000.
    .EXAMPLE
    Get-JmlUser -EmployeeId 'E1004'
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^E\d{4}$')]
        [string]$EmployeeId
    )

    $properties = 'id', 'userPrincipalName', 'displayName', 'givenName', 'surname', 'employeeId',
        'department', 'jobTitle', 'usageLocation', 'accountEnabled'

    $users = @(Get-MgUser -Filter "employeeId eq '$EmployeeId'" -Property $properties -All -ErrorAction Stop)

    if ($users.Count -gt 1) {
        throw "Found $($users.Count) users with EmployeeId '$EmployeeId', expected 0 or 1"
    }
    $users | Select-Object -First 1
}