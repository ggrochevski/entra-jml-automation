function Test-HrFeed {
    <#
    .SYNOPSIS
    Validates every row of an HR feed, including duplicate EmployeeIds across rows.
    .PARAMETER Rows
    All objects from Read-HrFeed.
    .PARAMETER Departments
    Allowed department names.
    .PARAMETER KnownEmployeeIds
    Optional. EmployeeIds known to exist.
    .EXAMPLE
    Test-HrFeed -Rows $rows -Departments 'Finance','IT','Sales'
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object[]]$Rows,
        [Parameter(Mandatory)] [string[]]$Departments,
        [string[]]$KnownEmployeeIds
    )

    $dupes = @($Rows | Where-Object EmployeeId | Group-Object EmployeeId |
               Where-Object Count -gt 1 | ForEach-Object Name)

    foreach ($row in $Rows) {
        $result = Test-HrRow -Row $row -Departments $Departments -KnownEmployeeIds $KnownEmployeeIds
        if ($row.EmployeeId -in $dupes) {
            $result.Errors += "Duplicate EmployeeId '$($row.EmployeeId)' in this file"
            $result.IsValid = $false
        }
        $result
    }
}
