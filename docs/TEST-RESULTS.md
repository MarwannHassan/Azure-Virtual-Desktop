# Test results and evidence quality

This document separates three things that are easy to blur together in a cloud lab:

1. **Reported result** — what the supplied project report says happened.
2. **Visible evidence** — what can actually be read in a captured screenshot.
3. **Current-state verification** — what still needs to be rechecked in the live Azure environment before the result can be treated as complete.

## Source report test matrix

| # | Test | Result recorded in the supplied report | Report status | Evidence / confidence note |
| --- | --- | --- | :---: | --- |
| 1 | Host-pool deployment | Two session hosts registered and Available | Pass | Session-host view shows both hosts healthy. |
| 2 | Entra join | Both hosts joined to the tenant, no domain controller | Pass | Described in the deployment guide; no selected direct join-status screenshot. |
| 3 | Full Desktop | Both Desktop-group users received a session | Pass | Windows App desktop resource is visible; per-user sign-in not fully represented. |
| 4 | RemoteApp | Two app-assigned users saw Notepad and Paint only | Pass | Captured app list shows Notepad and Task Manager, not Paint. Recheck. |
| 5 | User separation | Desktop and RemoteApp users saw different resources | Pass | Reported by the source test; no complete pair of user views selected. |
| 6 | Two concurrent sessions | Two sessions on one host when limit was 2 | Pass | A later screenshot shows 2 sessions on one host. |
| 7 | Breadth-first | One session on each host | Pass | Reported; no dedicated selected screenshot. |
| 8 | Depth-first | Host 0 had 0 sessions; Host 1 had 2 | Pass | Direct host-pool screenshot shows this distribution. |
| 9 | Maximum session limit | Limit 1 sent a subsequent session to another host | Pass | Configuration screen shows depth-first and max limit 1; complete run is reported. |
| 10 | FSLogix profile container | VHDX created in Azure Files at sign-in | Pass | Reported; selected screenshots do not directly show the final VHDX file. |
| 11 | Profile persistence | Test file created on one host appeared on the other | Pass | Reported; selected screenshots do not directly show the cross-host file comparison. |
| 12 | Start VM on Connect | A deallocated host powered on after a user connection | Pass | Role-assignment review screenshot exists; complete end-to-end state transition needs recheck. |
| 13 | No public RDP | No public IPs and TCP/3389 deny rule on subnet | Pass | Source report says Pass; selected images do not show both final NSG rule and subnet association. |
| 14 | Monitoring | Diagnostic setting active, but initial `WVDErrors` query empty | Partial | Diagnostic review image plus empty-query image. No rows were returned for selected range. |
| 15 | Autoscaling | Scaling plan configured and associated; phase transitions still in test | In test | Final review image shows Sunday repeat; runtime power-state validation is not conclusive. |

## Screenshots included in this repository

| File | Evidence type | Notes |
| --- | --- | --- |
| `images/evidence/entra-security-groups.jpg` | Identity setup | Names are visible; object IDs are blurred. |
| `images/evidence/windows-app-desktop-resource.jpg` | End-user client | Desktop resource card in Windows App. |
| `images/evidence/remoteapp-published-apps.jpg` | RemoteApp configuration | Shows Notepad and Task Manager; conflicts with the written Notepad + Paint target. |
| `images/evidence/azure-files-selected-network.jpg` | Storage network policy | Shows public network access enabled from selected networks and one virtual network. |
| `images/evidence/azure-files-rbac-role-selection.jpg` | Share-level RBAC setup | Role and group selection; captured before final assign confirmation. |
| `images/evidence/depth-first-session-host-distribution.jpg` | Host-pool live state | Shows 0 sessions on `avd-host-0` and 2 on `avd-host-1`; both Available. |
| `images/evidence/host-pool-session-limit.jpg` | Host-pool configuration | Depth-first and maximum session limit 1. |
| `images/evidence/start-vm-on-connect-role-review.jpg` | Azure RBAC setup | `Desktop Virtualization Power On Contributor` selected for Azure Virtual Desktop service principal; IDs blurred. |
| `images/evidence/log-analytics-workspace-review.jpg` | Workspace setup | Workspace creation review for `law-marwan-avd`. |
| `images/evidence/avd-diagnostic-setting-review.jpg` | Diagnostics setup | `allLogs` and workspace selected; save-state not independently demonstrated. |
| `images/evidence/log-analytics-empty-query-result.jpg` | Monitoring test | Empty query result; supports Partial status, not a success claim. |
| `images/evidence/scaling-plan-review-sunday-evidence.jpg` | Scaling plan setup | Plan assigned and enabled; schedule visibly repeats on Sunday. |

## Open verification items

### RemoteApp names

The written instructions specify Notepad and Paint (`mspaint.exe`), but the captured app-group list shows Notepad and Task Manager. Re-open the RemoteApp group and record the actual final application set.

### Microsoft Entra Kerberos and FSLogix

An intermediate identity-based-access screenshot shows Microsoft Entra Kerberos as Disabled / setup available. The report later explains that admin consent was missing and says the issue was fixed. Verify the live storage-account identity blade, consent state, profile VHDX creation, and cross-host profile persistence before promoting this result to an evidence-backed Pass.

### Azure Files network restrictions

One screenshot shows selected-network access. Another account overview appears to show all networks. Recheck the final Networking blade, permitted VNet/subnet list, and the service endpoint before using the storage account with real user profiles.

### NSG association and RDP deny rule

The source report says the NSG was created late and attached to the subnet with a TCP/3389 deny rule. The selected images do not show the final rule and subnet association together. Verify both in the current portal state.

### Autoscaling

The written schedule describes weekdays, but the final scaling-plan review screenshot says `Repeats on Sun`. The source test table explicitly says “In test”. Fix the schedule, observe actual power-state changes for at least one full cycle, and capture the result before marking it Pass.

### Monitoring

The diagnostic setting screenshot is a configuration-stage capture, and the selected `WVDErrors` query has no rows. Verify that diagnostic settings are saved and that connection events arrive after a fresh test session. Do not infer a healthy monitoring pipeline from an empty query.

## Evidence-handling standard used here

- Use the original screenshots as the source of truth; do not redraw or fabricate portal states.
- Crop browser tabs/address bars where possible and blur visible account, tenant, subscription or object identifiers.
- Keep configuration-stage screenshots captioned as configuration-stage evidence.
- Preserve Partial / In test labels until the corresponding runtime test is observed.
- Do not publish passwords, storage keys, private IPs that identify a production network, tenant IDs, subscription IDs, object IDs or account email addresses.
