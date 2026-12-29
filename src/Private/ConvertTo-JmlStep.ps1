function ConvertTo-JmlStep {
    <#
    .SYNOPSIS
    Builds one step record for the run result, with a UTC timestamp.
    .EXAMPLE
    ConvertTo-JmlStep -Step 'SetManager' -Status 'Succeeded'
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Step,
        [Parameter(Mandatory)]
        [ValidateSet('Succeeded', 'NoChange', 'Warning', 'Skipped', 'Failed')]
        [string]$Status,
        [string]$Message
    )

    [pscustomobject]@{
        step    = $Step
        status  = $Status
        at      = [datetime]::UtcNow.ToString('s') + 'Z'
        message = $Message
    }
}