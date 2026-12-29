function Wait-JmlLicense {
    <#
    .SYNOPSIS
    Waits for a group-based license to show on a user and returns one step record.
    .DESCRIPTION
    Only reads. The license comes from group membership and is never assigned here.
    .PARAMETER UserId
    Entra object ID of the user.
    .PARAMETER Enabled
    The licenseVerify value from config/settings.json. False returns Skipped.
    .PARAMETER SkuPartNumber
    License to look for. Default is Microsoft Entra ID P2.
    .EXAMPLE
    Wait-JmlLicense -UserId $user.Id -Enabled $settings.licenseVerify
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$UserId,
        [Parameter(Mandatory)] [bool]$Enabled,
        [string]$SkuPartNumber = 'AAD_PREMIUM_P2',
        [ValidateRange(1, 600)] [int]$TimeoutSeconds = 180,
        [ValidateRange(1, 60)] [int]$IntervalSeconds = 10
    )

    if (-not $Enabled) {
        return ConvertTo-JmlStep -Step 'VerifyLicense' -Status 'Skipped' -Message 'licenseVerify is false'
    }

    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    $firstLook = $true
    while ($true) {
        $skus = @(Get-MgUserLicenseDetail -UserId $UserId -ErrorAction Stop | ForEach-Object SkuPartNumber)
        $seconds = [int]$timer.Elapsed.TotalSeconds

        if ($SkuPartNumber -in $skus) {
            if ($firstLook) {
                return ConvertTo-JmlStep -Step 'VerifyLicense' -Status 'NoChange' -Message "$SkuPartNumber already present"
            }
            return ConvertTo-JmlStep -Step 'VerifyLicense' -Status 'Succeeded' -Message "$SkuPartNumber present after $seconds s"
        }
        if ($seconds -ge $TimeoutSeconds) {
            return ConvertTo-JmlStep -Step 'VerifyLicense' -Status 'Warning' -Message "$SkuPartNumber not present after $seconds s"
        }
        $firstLook = $false
        Start-Sleep -Seconds $IntervalSeconds
    }
}