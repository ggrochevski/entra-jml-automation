function Invoke-Joiner {
    <#
    .SYNOPSIS
    Processes one joiner and returns a result with one entry per step.
    .DESCRIPTION
    Creates the user only when the EmployeeId does not exist, then sets the manager,
    adds groups and checks the license. Safe to run again: it fixes only what is missing.
    .PARAMETER DesiredState
    One object from Get-DesiredState with Action Join.
    .PARAMETER LicenseVerify
    The licenseVerify value from config/settings.json.
    .EXAMPLE
    Invoke-Joiner -DesiredState $state -LicenseVerify $settings.licenseVerify
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [pscustomobject]$DesiredState,
        [Parameter(Mandatory)] [bool]$LicenseVerify
    )

    $id = $DesiredState.EmployeeId
    $steps = [System.Collections.Generic.List[object]]::new()
    $errorMessage = $null
    $isDisabled = $false

    try {
        $user = Get-JmlUser -EmployeeId $id
        if ($user) {
            $userId = $user.Id
            $isDisabled = -not $user.AccountEnabled
            if ($isDisabled) {
                $steps.Add((ConvertTo-JmlStep -Step 'CreateUser' -Status 'Skipped' -Message 'User exists but is disabled (possible rehire)'))
            }
            else {
                $steps.Add((ConvertTo-JmlStep -Step 'CreateUser' -Status 'NoChange'))
            }
        }
        else {
            $new = New-JmlUser -DesiredState $DesiredState
            $userId = $new.Id
            $note = if ($new.HadCollision) { "UPN collision: created as $($new.Upn.Split('@')[0])" } else { '' }
            $steps.Add((ConvertTo-JmlStep -Step 'CreateUser' -Status 'Succeeded' -Message $note))

            # Entra needs a moment before a new user can be found (up to 60 s)
            for ($try = 0; $try -lt 12 -and -not (Get-JmlUser -EmployeeId $id); $try++) {
                Start-Sleep -Seconds 5
            }
        }

        if (-not $isDisabled) {
            $steps.Add((Set-JmlManager -UserId $userId -ManagerId $DesiredState.ManagerId))
            Add-JmlGroupMembership -UserId $userId -GroupName $DesiredState.Groups |
                ForEach-Object { $steps.Add($_) }
            $steps.Add((Wait-JmlLicense -UserId $userId -Enabled $LicenseVerify))
        }
    }
    catch {
        $errorMessage = $_.Exception.Message
    }

    $failed = @($steps | Where-Object status -eq 'Failed')
    if (-not $errorMessage -and $failed) { $errorMessage = $failed.message -join '; ' }

    $status = if ($errorMessage) { 'Failed' }
        elseif ($isDisabled) { 'Skipped' }
        elseif ('Succeeded' -in $steps.status) { 'Succeeded' }
        else { 'NoChange' }

    [pscustomobject]@{
        employeeId = $id
        action     = $DesiredState.Action
        status     = $status
        steps      = $steps.ToArray()
        error      = $errorMessage
    }
}