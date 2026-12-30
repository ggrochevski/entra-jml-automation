function Get-TemporaryPassword {
    <#
    .SYNOPSIS
    Returns a random temporary password with lower, upper, digit and symbol characters.
    .DESCRIPTION
    Uses a cryptographic random generator. Never log or write the result to the run output.
    .EXAMPLE
    $password = Get-TemporaryPassword
    #>
    [CmdletBinding()]
    param(
        [ValidateRange(12, 64)] [int]$Length = 16
    )

    $rng  = [System.Security.Cryptography.RandomNumberGenerator]
    $sets = 'abcdefghijkmnpqrstuvwxyz', 'ABCDEFGHJKLMNPQRSTUVWXYZ', '23456789', '!@#$%*-_=+'
    $all  = -join $sets

    # One character from each set, then fill the rest from all sets
    $chars = @(foreach ($set in $sets) { $set[$rng::GetInt32($set.Length)] })
    while ($chars.Count -lt $Length) { $chars += $all[$rng::GetInt32($all.Length)] }

    # Shuffle so the first four positions are not predictable
    -join ($chars | Sort-Object { $rng::GetInt32([int]::MaxValue) })
}