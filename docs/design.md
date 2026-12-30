# Design notes

## Tenant
- Test tenant: Default Directory (Entra ID P2 trial)
- P2 trial: started 2026-12-25, expires 2027-01-25 (recurring billing off)
- License SKU: Microsoft Entra ID P2 (SkuId 84a661c4-e949-4bd2-a560-ed7766fcaf2b)
- License group: JML-Lic-P2 is the only group with a license (group-based licensing)
- Setup admin: cloud-only member Global Admin for portal and billing work (the personal account can't use billing pages)
- Test users: JML Test Apps (in both app groups), JML Test License (license group only, no app access)

## App identity
- App: jml-automation (certificate auth, AppOnly)
- Certificate expires: 2027-06-07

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

### SSO apps
| App | Protocol | Assigned group | Assignment required |
|---|---|---|---|
| JML SAML Toolkit | SAML (Microsoft Entra SAML Toolkit, gallery app) | JML-App-SAML | Yes |
| JML OIDC Test | OIDC (single tenant, ID tokens only, no client secret) | JML-App-OIDC | Yes |

- Only groups are assigned, never users, so access follows group membership
- OIDC permissions: openid and profile (delegated), with admin consent. Apps that require assignment need tenant-wide consent
- Granting admin consent also assigned the admin to the app directly; that assignment was removed
- OIDC redirect URI: http://localhost:8400. The token is decoded locally; https://jwt.ms stopped working in Dec 2026
- Proof: member signs in, non-member is blocked with AADSTS50105 (evidence/phase-03-*)

Known limits:
- Global Administrators bypass "Assignment required", so never test access with an admin account
- The local decode reads the ID token but does not verify its signature; a real app must
- The OIDC test uses the implicit flow; a production web app should use the authorization code flow with PKCE

### Joiner
Order: find by EmployeeId, create if missing, set manager, add groups, check license.
- Step statuses: Succeeded, NoChange, Warning, Skipped, Failed
- Row status: Failed if any step failed; Succeeded if anything changed; otherwise NoChange
- Blank or unknown manager = Warning, and the user is still created
- Existing but disabled user = Skipped (possible rehire; rule to be decided after Phase 7)
- The UPN domain comes from the JML_UPN_DOMAIN environment variable
- Temporary passwords go only to out/temp-passwords.csv (git-ignored), deleted after testing
- Proof: 5 joiners tested against both apps, 10 of 10 results match the access map (evidence/phase-05-*)

Known limits:
- Entra reads can lag behind writes, so an immediate rerun can report Succeeded for a change already made. Wait a few minutes before a rerun
- The joiner does not correct department or title on an existing user; that is the mover's job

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
Protected: break-glass admin, personal admin, setup admin.

### Row statuses
Succeeded, NoChange, Skipped, Failed

### Output
One JSON file per run in out/. No passwords, ever.

### Temporary passwords
Random, force change at next sign-in, never logged. Production would use a Temporary Access Pass (TAP) or SSPR.

### Trial-aware config
config/settings.json: "licenseVerify": true. Set it to false after the P2 trial ends (2027-01-25).