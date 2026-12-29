function Add-JmlGroupMembership {
    <#
    .SYNOPSIS
    Adds a user to one or more JML- groups and returns one step record per group.
    .DESCRIPTION
    Existing membership returns NoChange. A missing group returns Failed and the rest continue.
    .PARAMETER UserId
    Entra object ID of the user.
    .PARAMETER GroupName
    Group display names from Get-DesiredState. Only JML- groups are accepted.
    .EXAMPLE
    Add-JmlGroupMembership -UserId $user.Id -GroupName $state.Groups
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)] [string]$UserId,
        [Parameter(Mandatory)] [string[]]$GroupName
    )

    $currentIds = @(Get-MgUserMemberOf -UserId $UserId -All -ErrorAction Stop | ForEach-Object Id)

    foreach ($name in $GroupName) {
        $step = "AddToGroup:$name"
        try {
            if ($name -notlike 'JML-*') { throw "'$name' is not a JML- group" }

            $groups = @(Get-MgGroup -Filter "displayName eq '$name'" -Property id -ErrorAction Stop)
            if ($groups.Count -ne 1) { throw "Expected 1 group named '$name', found $($groups.Count)" }

            if ($groups[0].Id -in $currentIds) {
                ConvertTo-JmlStep -Step $step -Status 'NoChange'
                continue
            }
            if ($PSCmdlet.ShouldProcess($UserId, "Add to group $name")) {
                New-MgGroupMember -GroupId $groups[0].Id -DirectoryObjectId $UserId -ErrorAction Stop
                ConvertTo-JmlStep -Step $step -Status 'Succeeded'
            }
        }
        catch {
            # Entra reads can lag behind writes, so "already exists" means the user is already a member
            if ($_.Exception.Message -match 'already exist') {
                ConvertTo-JmlStep -Step $step -Status 'NoChange' -Message 'Entra says already a member'
            }
            else {
                ConvertTo-JmlStep -Step $step -Status 'Failed' -Message $_.Exception.Message
            }
        }
    }
}