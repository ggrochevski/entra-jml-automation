function ConvertTo-UpnPrefix {
    <#
    .SYNOPSIS
    Builds a first.last UPN prefix using only a-z, 0-9 and one dot.
    .DESCRIPTION
    Removes accents, apostrophes, spaces and symbols. Collisions are handled by the joiner.
    .EXAMPLE
    ConvertTo-UpnPrefix -FirstName 'Liam' -LastName "O'Brien"   # liam.obrien
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$FirstName,
        [Parameter(Mandatory)] [string]$LastName
    )

    $parts = foreach ($name in $FirstName, $LastName) {
        $noAccents = -join ($name.Normalize([Text.NormalizationForm]::FormD).ToCharArray() |
            Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
        $noAccents.ToLowerInvariant() -replace '[^a-z0-9]', ''
    }
    $parts -join '.'
}
