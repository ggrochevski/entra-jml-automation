mkdir docs
@"
# Design notes

## Tenant
- Test tenant: Default Directory (Entra ID Free)
- P2 trial: not activated yet

## App identity
- App: jml-automation (certificate auth, AppOnly)
- Certificate expires: 2027-06-07
"@ | Set-Content docs\design.md -Encoding utf8
git add docs
git commit -m "Add design notes"
git push

## Design decisions

### Source file: data/hr-feed.csv
Columns: EmployeeId, FirstName, LastName, Department, JobTitle, ManagerId, StartDate, EndDate, Action
- EmployeeId is the key (stored in the user's employeeId attribute), never the name
- ManagerId blank = warning, not failure
- Dates are ISO (yyyy-MM-dd); leavers need EndDate
- Action: Join, Move or Leave; anything else = failed row

### Naming
- UPN: first.last@<tenant>.onmicrosoft.com; on collision append a number and log it
- Groups: JML-Dept-<Department>, JML-App-<Name>, JML-Lic-P2

### Access model (config/access-map.json)
| Department | Groups |
|---|---|
| Finance | JML-Dept-Finance, JML-App-SAML, JML-Lic-P2 |
| IT | JML-Dept-IT, JML-App-SAML, JML-App-OIDC, JML-Lic-P2 |
| Sales | JML-Dept-Sales, JML-App-OIDC, JML-Lic-P2 |

Group licensing and app assignment ignore nested groups, so users are added directly to every group that grants something.

### Decision rule (every row)
1. Look up user by EmployeeId
2. Work out desired state from row + access map
3. Compare with actual state in Entra
4. Change only what differs (or report it in dry run)

### Leaver order
1. Disable account  2. Revoke sessions  3. Remove JML- groups  4. Keep the user object
Revocation stops new tokens; already-issued tokens can live up to ~1 hour.

### Protected accounts
config/protected.json (git-ignored; template in protected.example.json). Matching rows = Skipped.

### Row statuses
Succeeded, NoChange, Skipped, Failed

### Output
One JSON file per run in out/. No passwords, ever.

### Temporary passwords
Random, force change at next sign-in, never logged. Production would use a Temporary Access Pass (TAP) or SSPR.

### Trial-aware config
config/settings.json: "licenseVerify": true. Set it to false after the P2 trial ends.