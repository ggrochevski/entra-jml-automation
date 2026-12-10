function Read-HrFeed {
    <#
    .SYNOPSIS
    Reads the HR CSV and returns one clean object per row.
    .DESCRIPTION
    Trims whitespace from every header and value and adds the source line number.
    Values stay as strings: Test-HrRow validates them, so a bad date is reported, not thrown.
    .PARAMETER Path
    Path to the HR CSV file.
    .EXAMPLE
    Read-HrFeed -Path ./tests/data/02-changes.csv
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path
    )

    $line = 1  # line 1 is the header
    foreach ($row in Import-Csv -Path $Path) {
        $line++
        $clean = [ordered]@{ RowNumber = $line }
        foreach ($prop in $row.PSObject.Properties) {
            $clean[$prop.Name.Trim()] = if ($null -ne $prop.Value) { $prop.Value.Trim() } else { '' }
        }
        [pscustomobject]$clean
    }
}