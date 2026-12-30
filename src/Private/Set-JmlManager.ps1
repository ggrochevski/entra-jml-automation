function Set-JmlManager {
    <#
    .SYNOPSIS
    Sets a user's manager by EmployeeId and returns one step record.
    .DESCRIPTION
    A blank or unknown manager returns a Warning step instead of an error.
    Returns NoChange when the manager is already correct.
    .PARAMETER UserId
    Entra object ID of the user.
    .PARAMETER ManagerId
    EmployeeId of the manager. Can be blank.
    .EXAMPLE
    Set-JmlManager -UserId $user.Id -ManagerId 'E1001'
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)] [string]$UserId,
        [string]$ManagerId
    )

    if (-not $ManagerId) {
        return ConvertTo-JmlStep -Step 'SetManager' -Status 'Warning' -Message 'No ManagerId in the HR row'
    }
    if ($ManagerId -notmatch '^E\d{4}$') {
        return ConvertTo-JmlStep -Step 'SetManager' -Status 'Warning' -Message "ManagerId '$ManagerId' is not in the format E0000"
    }

    $manager = Get-JmlUser -EmployeeId $ManagerId
    if (-not $manager) {
        return ConvertTo-JmlStep -Step 'SetManager' -Status 'Warning' -Message "ManagerId '$ManagerId' not found"
    }

    $current = Get-MgUser -UserId $UserId -Property id -ExpandProperty 'manager($select=id)' -ErrorAction Stop
    if ($current.Manager.Id -eq $manager.Id) {
        return ConvertTo-JmlStep -Step 'SetManager' -Status 'NoChange'
    }

    if ($PSCmdlet.ShouldProcess($UserId, "Set manager to $ManagerId")) {
        $body = @{ '@odata.id' = "https://graph.microsoft.com/v1.0/users/$($manager.Id)" }
        Set-MgUserManagerByRef -UserId $UserId -BodyParameter $body -ErrorAction Stop
        ConvertTo-JmlStep -Step 'SetManager' -Status 'Succeeded' -Message "Manager set to $ManagerId"
    }
}