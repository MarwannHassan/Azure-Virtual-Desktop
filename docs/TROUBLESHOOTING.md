# Troubleshooting notes

These are the failures and confusing states recorded in the supplied AVD lab material, with the root cause or next diagnostic step separated from assumptions.

## 1. FSLogix profile containers did not mount

**Observed:** Sign-in failed or the FSLogix profile was not attached. The initial investigation focused on share permissions.

**Root cause recorded in the source report:** Tenant admin consent for the Microsoft Graph permissions used by the Azure Files Microsoft Entra Kerberos integration had not been granted.

**What to check:**

1. Confirm Microsoft Entra Kerberos is enabled for the storage account's identity-based access configuration.
2. Review the Entra application/service principal created by the setup flow and grant the required admin consent using an appropriately privileged administrator.
3. Confirm the session host can obtain the required Kerberos ticket for the Azure Files endpoint.
4. Confirm the user has both share-level RBAC and the required directory/file ACL permissions.
5. Confirm the FSLogix `VHDLocations` value points to the right account and share.

Authentication and authorization are separate. A user can have an identity ticket and still be denied by the share or directory ACL.

## 2. FSLogix UNC path pointed at the wrong storage account

One script block in the source guide sets both `$StorageAccountName` and `$FileShareName` to `fslogix`, which would construct:

```text
\\fslogix.file.core.windows.net\fslogix
```

The source appendix and profile-path text identify the actual storage account as `marwanavd33` and the share as `fslogix`:

```text
\\marwanavd33.file.core.windows.net\fslogix
```

The included script uses separate, configurable storage-account and file-share parameters. Change them for your own deployment.

## 3. No Network Security Group was attached at initial deployment

**Observed:** The source report says the session hosts were deployed before an NSG was associated with their subnet. They had no public IPs, but the design still lacked the intended independent RDP deny control.

**Correction recorded:** An NSG was created, a deny rule for inbound TCP/3389 from Any at priority 100 was added, and the NSG was associated with the host subnet.

**Verify:**

- `nsg-avd-marwan` contains `Deny-Inbound-RDP`.
- The rule uses TCP / destination port 3389 / Deny / priority 100.
- The NSG is associated with `Subnet-AVD-marwa`.
- Neither session host has a public IP.
- Outbound AVD service connectivity remains available.

The NSG creation blade alone does not prove that it is associated with the subnet.

## 4. Scaling-plan wizard rejects phase start times

**Observed error:** “The start time should be later than previous tab start time”.

**Cause recorded in the source guide:** The phase start times were not entered in a strictly increasing sequence.

**Fix:** Set a single time zone first, then confirm the schedule order from ramp-up through peak, ramp-down and off-peak. Read back every time in the portal before saving. The actual schedule should be tested against observed VM power states, not just accepted by the wizard.

**Evidence warning:** The final review screenshot in the archive shows a Sunday repeat even though the target is described as a weekday schedule. Keep autoscaling marked “In test” until corrected and verified.

## 5. Log Analytics query returns no rows

**Observed:** An initial `WVDErrors` query returned no rows for its selected time range.

**Possible checks:**

- Verify the diagnostic setting is saved on the correct AVD resource.
- Verify `allLogs` or the required categories are selected and the correct Log Analytics workspace is the destination.
- Generate a new test connection after the setting is saved.
- Expand the time range to account for ingestion delay.
- Check that the workspace and query tables match the current AVD diagnostic schema.

An empty query does not prove that the service is healthy or that logging is configured correctly. The source report leaves Monitoring at Partial.

## 6. RemoteApp list does not match the runbook

**Observed:** The written instructions describe Notepad and Paint, but the screenshot of the application group lists Notepad and Task Manager.

**Fix:** Open the RemoteApp group, inspect the actual published application paths, remove any unintended app, and publish the required executable. Re-test as a RemoteApp-only user and update the documentation to match the real final state.

## 7. Azure Files network access appears inconsistent

**Observed:** One screenshot shows the account set to selected-network access; another overview appears to show all networks.

**Fix:** Re-open Storage account → Networking and confirm the final mode and permitted VNet/subnet list. Check that the service endpoint is enabled on the selected subnet. Do not rely on an old screenshot when the live configuration can be queried.

## Diagnostic commands and settings

Run on the session host only when needed and with administrator rights. These commands are inspection aids; do not paste secrets into the console or repository.

```powershell
# Confirm FSLogix profile registry values
Get-ItemProperty 'HKLM:\SOFTWARE\FSLogix\Profiles' |
  Select-Object Enabled, VHDLocations, VolumeType, IsDynamic, SizeInMBs

# Confirm cloud Kerberos ticket retrieval setting
Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa\Kerberos\Parameters' |
  Select-Object CloudKerberosTicketRetrievalEnabled

# Inspect Kerberos tickets for the Azure Files endpoint
klist
```

Use the [FSLogix documentation](https://learn.microsoft.com/fslogix/) and [Azure Files identity authentication guidance](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-identity-auth-hybrid-identities-enable) for current platform-specific diagnostics.
