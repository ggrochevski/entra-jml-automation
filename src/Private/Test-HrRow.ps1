function Test-HrRow {
    <#
    .SYNOPSIS
    Validates one HR row and returns every reason it fails, plus warnings.
    .PARAMETER Row
    One object from Read-HrFeed.
    .PARAMETER Departments
    Allowed department names (the keys of access-map.json).
    .PARAMETER KnownEmployeeIds
    Optional. EmployeeIds known to exist; used to warn about unknown managers.
    .EXAMPLE
    Test-HrRow -Row $row -Departments 'Finance','IT','Sales'
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [pscustomobject]$Row,
        [Parameter(Mandatory)] [string[]]$Departments,
        [string[]]$KnownEmployeeIds
    )

    $errors = [System.Collections.Generic.List[string]]::new()
    $warnings = [System.Collections.Generic.List[string]]::new()

    foreach ($field in 'EmployeeId', 'FirstName', 'LastName', 'Department', 'JobTitle', 'StartDate', 'Action') {
        if ([string]::IsNullOrWhiteSpace($Row.$field)) { $errors.Add("Missing $field") }
    }

    if ($Row.EmployeeId -and $Row.EmployeeId -notmatch '^E\d{4}$') {
        $errors.Add("EmployeeId '$($Row.EmployeeId)' is not in the format E0000")
    }
    if ($Row.Action -and $Row.Action -notin 'Join', 'Move', 'Leave') {
        $errors.Add("Unknown Action '$($Row.Action)'")
    }
    if ($Row.Department -and $Row.Department -notin $Departments) {
        $errors.Add("Unknown Department '$($Row.Department)'")
    }

    $start = $null; $end = $null
    foreach ($field in 'StartDate', 'EndDate') {
        $value = $Row.$field
        if ([string]::IsNullOrWhiteSpace($value)) { continue }
        $parsed = [datetime]::MinValue
        if ([datetime]::TryParseExact($value, 'yyyy-MM-dd', [cultureinfo]::InvariantCulture,
                [System.Globalization.DateTimeStyles]::None, [ref]$parsed)) {
            if ($field -eq 'StartDate') { $start = $parsed } else { $end = $parsed }
        }
        else {
            $errors.Add("$field '$value' is not a valid yyyy-MM-dd date")
        }
    }
    if ($Row.Action -eq 'Leave' -and [string]::IsNullOrWhiteSpace($Row.EndDate)) {
        $errors.Add('Leave row needs an EndDate')
    }
    if ($start -and $end -and $end -lt $start) { $errors.Add('EndDate is before StartDate') }

    if ([string]::IsNullOrWhiteSpace($Row.ManagerId)) {
        $warnings.Add('No ManagerId: user will have no manager')
    }
    elseif ($KnownEmployeeIds -and $Row.ManagerId -notin $KnownEmployeeIds) {
        $warnings.Add("ManagerId '$($Row.ManagerId)' not found")
    }

    [pscustomobject]@{
        RowNumber  = $Row.RowNumber
        EmployeeId = $Row.EmployeeId
        Action     = $Row.Action
        IsValid    = ($errors.Count -eq 0)
        Errors     = $errors.ToArray()
        Warnings   = $warnings.ToArray()
    }
}
