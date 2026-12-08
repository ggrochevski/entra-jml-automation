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