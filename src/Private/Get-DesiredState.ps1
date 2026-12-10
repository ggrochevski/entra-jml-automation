function Get-DesiredState {
    <#
    .SYNOPSIS
    Turns one valid HR row into the state the user should have in Entra.
    .DESCRIPTION
    Joiners and movers get the groups from the access map. Leavers end disabled with no JML groups.
    .PARAMETER Row
    One valid object from Read-HrFeed (check it with Test-HrRow first).
    .PARAMETER AccessMap
    Department-to-groups hashtable (access-map.json read with ConvertFrom-Json -AsHashtable).
    .PARAMETER UsageLocation
    Two-letter country code, required before a license can apply. Default US.
    .EXAMPLE
    Get-DesiredState -Row $row -AccessMap $map
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [pscustomobject]$Row,
        [Parameter(Mandatory)] [hashtable]$AccessMap,
        [string]$UsageLocation = 'US'
    )

    $isLeaver = $Row.Action -eq 'Leave'
    $culture  = [cultureinfo]::InvariantCulture

    [pscustomobject]@{
        EmployeeId     = $Row.EmployeeId
        Action         = $Row.Action
        GivenName      = $Row.FirstName
        Surname        = $Row.LastName
        DisplayName    = "$($Row.FirstName) $($Row.LastName)"
        UpnPrefix      = ConvertTo-UpnPrefix -FirstName $Row.FirstName -LastName $Row.LastName
        Department     = $Row.Department
        JobTitle       = $Row.JobTitle
        ManagerId      = if ($Row.ManagerId) { $Row.ManagerId } else { $null }
        UsageLocation  = $UsageLocation
        StartDate      = [datetime]::ParseExact($Row.StartDate, 'yyyy-MM-dd', $culture)
        EndDate        = if ($Row.EndDate) { [datetime]::ParseExact($Row.EndDate, 'yyyy-MM-dd', $culture) } else { $null }
        AccountEnabled = -not $isLeaver
        Groups         = if ($isLeaver) { @() } else { @($AccessMap[$Row.Department]) }
    }
}