# Implementation guide — 29 steps

This guide reorganizes the supplied lab into a reproducible sequence. It keeps the resource names and configuration values from the source material, but separates the teardown instructions from the last verification step and corrects the FSLogix share path used by the first script block.

> **Lab scope:** East US, one resource group, one VNet/subnet, a pooled host pool with two Windows 11 Enterprise multi-session VMs, Entra ID join, Azure Files/FSLogix, Log Analytics and a power-management scaling plan. Use your own subscription, tenant and test identities. Never copy passwords, tenant IDs, subscription IDs or object IDs into the repository.

## Phase A — Identity and network foundation

### 01 · Verify the Azure subscription

**Portal:** Azure Portal → Subscriptions → select the intended subscription → Overview and Access control (IAM).

Check that the subscription is Active and that your account has the permissions required to create the resources and role assignments in this guide. Note which subscription you are working in, but do not publish its ID. If your account cannot create RBAC assignments, get the required access from the subscription owner before continuing.

### 02 · Create the Microsoft Entra security groups

**Portal:** Microsoft Entra ID → Groups → All groups → New group.

Create Security groups with Assigned membership. The source guide uses four groups:

| Group | Membership purpose |
| --- | --- |
| `AVD-task-All-Users` | Users 1–4; session-host sign-in and share access |
| `AVD-task-Desktop-Users` | Users 1–2; full desktop entitlement |
| `AVD-task-RemoteApp-Users` | Users 3–4; RemoteApp entitlement |
| `AVD-task-Storage-Admins` | Lab administrator; elevated share administration |

Use test accounts that you control. The Desktop and RemoteApp groups must remain separate so the later entitlement test is meaningful.

### 03 · Create the resource group

**Portal:** Resource groups → Create.

| Setting | Value |
| --- | --- |
| Name | `AVD-marwan` |
| Region | East US |
| Subscription | Your selected active subscription |

Keep the lab resources in this group to simplify access scoping, cost review and teardown.

### 04 · Create the VNet and session-host subnet

**Portal:** Virtual networks → Create.

| Setting | Value |
| --- | --- |
| VNet | `VNet-marwa-AVD` |
| Address space | `10.10.0.0/16` |
| Subnet | `Subnet-AVD-marwa` |
| Subnet range | `10.10.1.0/24` |
| Region / resource group | East US / `AVD-marwan` |

The session hosts use private addresses in this subnet. The supplied lab notes mention default outbound access; verify the outbound connectivity model for your subscription and current Azure networking design before deployment. Do not rely on legacy default outbound access for a production network.

### 05 · Create the Network Security Group

**Portal:** Network security groups → Create.

Create `nsg-avd-marwan` in `AVD-marwan`, East US. Add this inbound rule:

| Field | Value |
| --- | --- |
| Source | Any |
| Source ports | `*` |
| Destination | Any |
| Destination port | `3389` |
| Protocol | TCP |
| Action | Deny |
| Priority | `100` |
| Name | `Deny-Inbound-RDP` |

Associate the NSG with `Subnet-AVD-marwa`. Verify the association in the subnet blade; creating the NSG alone does not protect the hosts. Keep required AVD outbound connectivity available. The source report says the NSG was added late, after the hosts were deployed; this is a lab sequencing issue, not a recommended order.

### 06 · Enable the Microsoft.Storage service endpoint

**Portal:** Virtual networks → `VNet-marwa-AVD` → Subnets → `Subnet-AVD-marwa` → Service endpoints.

Enable `Microsoft.Storage` and save. A service endpoint does not make the file share private by itself; the storage account's Networking rules must also allow the intended subnet.

## Phase B — AVD host-pool foundation

### 07 · Create a pooled host pool and two session hosts

**Portal:** Azure Virtual Desktop → Host pools → Create.

Host-pool values:

| Setting | Value |
| --- | --- |
| Resource group | `AVD-marwan` |
| Host pool name | `hp-avd-marwan` |
| Region | East US |
| Validation environment | No |
| Preferred app group type | Desktop |
| Host pool type | Pooled |
| Initial load balancing | Breadth-first |
| Maximum session limit | `2` |

On the Virtual Machines tab, add two hosts:

| Setting | Value |
| --- | --- |
| Name prefix | `avd-host` |
| Number of VMs | `2` |
| Image | Windows 11 Enterprise multi-session, latest supported image available to the subscription |
| Size | `Standard_D2as_v5` |
| OS disk | Standard SSD |
| VNet / subnet | `VNet-marwa-AVD` / `Subnet-AVD-marwa` |
| Public inbound ports | None |
| Public IP | None |
| Join type | Microsoft Entra ID |
| Intune enrollment | No, for this lab |

The expected host names are `avd-host-0` and `avd-host-1`. Use a strong unique local administrator password, but never include it in a script, README or screenshot. AVD's normal session traffic is not inbound RDP; consult the current [network connectivity requirements](https://learn.microsoft.com/en-us/azure/virtual-desktop/network-connectivity) when designing outbound rules.

### 08 · Verify the session hosts and grant VM login rights

**Portal:** Azure Virtual Desktop → Host pools → `hp-avd-marwan` → Session hosts.

Confirm both hosts are registered, Available and healthy. Then open `AVD-marwan` → Access control (IAM) → Add role assignment:

| Role | Member | Scope |
| --- | --- | --- |
| Virtual Machine User Login | `AVD-task-All-Users` | `AVD-marwan` |

This is an OS sign-in permission. It is different from the user's AVD application-group entitlement. Grant only the role needed by the lab users; do not use broad Contributor permissions as a shortcut.

### 09 · Create the workspace and assign Desktop users

**Portal:** Azure Virtual Desktop → Workspaces → Create.

Create `ws-avd-marwan` in `AVD-marwan`, East US. Associate the Desktop Application Group created with `hp-avd-marwan` if it is not already associated by the host-pool wizard. Then open that Desktop Application Group → Assignments and add `AVD-task-Desktop-Users`.

Avoid creating duplicate workspace associations.

### 10 · Test full-desktop access

Open [Windows App](https://windows.cloud.microsoft/) in a browser or supported client. Sign in as User 1 and User 2 separately. In Devices, open the assigned desktop and confirm that a Windows desktop session starts. Check the host pool's session list to confirm the sessions are visible.

Use a non-administrator test identity. An administrator's access can mask incorrect group assignments.

## Phase C — RemoteApp and user separation

### 11 · Create the RemoteApp application group

**Portal:** Azure Virtual Desktop → Application groups → Create.

| Setting | Value |
| --- | --- |
| Name | `ag-avd-marwan-remoteapp` |
| Type | RemoteApp |
| Host pool | `hp-avd-marwan` |
| Workspace | `ws-avd-marwan` |
| Resource group / region | `AVD-marwan` / East US |

Reuse the same host pool. A separate host pool is not required just to publish a different set of applications.

### 12 · Publish two sample applications

The written source guide specifies these paths:

| Display name | Executable |
| --- | --- |
| Notepad | `C:\Windows\System32\notepad.exe` |
| Paint | `C:\Windows\System32\mspaint.exe` |

In `ag-avd-marwan-remoteapp` → Applications → Add, choose the application from Start menu or enter its file path. Confirm that the executable exists on the session hosts before publishing. **Evidence caveat:** the supplied application-list screenshot displays Notepad and Task Manager, not Paint. Verify the final application list before stating that Paint is published.

### 13 · Assign RemoteApp users

Open `ag-avd-marwan-remoteapp` → Assignments and add `AVD-task-RemoteApp-Users`. Do not add the Desktop group unless the lab objective changes.

### 14 · Test RemoteApp access and user separation

Sign in as User 3 and User 4 using Windows App. Open Apps and check that the intended RemoteApps are visible and launch successfully. Sign in as User 1 and check that the user receives the Desktop entitlement instead of the RemoteApp-only set.

Record the exact application names shown by the live app group; do not infer them from the written plan.

## Phase D — Azure Files and FSLogix

### 15 · Create the storage account and file share

**Portal:** Storage accounts → Create.

| Setting | Value from the lab |
| --- | --- |
| Storage account | `marwanavd33` (globally unique; change if unavailable) |
| Region / resource group | East US / `AVD-marwan` |
| Performance | Standard |
| Redundancy | LRS |
| Account kind | StorageV2 |
| Secure transfer | Enabled |
| Minimum TLS | 1.2 |
| Allow blob anonymous access | Disabled |
| Hierarchical namespace | Disabled |

After deployment, create a file share named `fslogix` with a 50 GiB quota. Storage account names must be globally unique; use your own name if `marwanavd33` is not available.

### 16 · Restrict Azure Files network access

**Portal:** Storage account → Networking → Public network access.

The intended rule is **Enabled from selected virtual networks**, allowing `VNet-marwa-AVD` and `Subnet-AVD-marwa`. Save and re-open the blade to confirm the final state. The supplied screenshots conflict: one shows selected-network access and another overview appears to show unrestricted access. Treat the live recheck as mandatory.

### 17 · Enable Microsoft Entra Kerberos for Azure Files

**Portal:** Storage account → File shares → Identity-based access.

Choose Microsoft Entra Kerberos and follow the current Microsoft setup guide. Complete the required tenant consent for the Microsoft Graph permissions / application created by the configuration flow. The source report identifies missing tenant admin consent as the root cause of its initial FSLogix profile-mount failure.

The archive contains an intermediate screenshot that still shows Entra Kerberos as Disabled. Therefore, confirm the live blade shows the intended enabled state before considering this phase complete. See [Azure Files identity-based authentication](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-identity-auth-hybrid-identities-enable).

### 18 · Assign Azure Files share permissions and directory ACLs

On the `fslogix` file share → Access control (IAM), assign:

| Role | Group | Scope |
| --- | --- | --- |
| Storage File Data SMB Share Contributor | `AVD-task-All-Users` | File share |
| Storage File Data SMB Share Elevated Contributor | `AVD-task-Storage-Admins` | File share |

Then configure the directory/file permissions using the Azure portal's **Manage access** experience where supported for cloud-only Entra identities. The source guide's intended ACL model is:

| Principal | Permission | Applies to |
| --- | --- | --- |
| `AVD-task-All-Users` | Modify | This folder only |
| `CREATOR OWNER` | Modify | Subfolders and files only |
| `AVD-task-Storage-Admins` | Full Control | This folder, subfolders and files |

Share-level RBAC and directory/file ACLs are separate authorization layers. Do not assume that granting the share role automatically grants all required directory permissions. Avoid using storage account keys in the session hosts.

### 19 · Configure FSLogix on both session hosts

Run the included [`Configure-FSLogix.ps1`](../scripts/Configure-FSLogix.ps1) on `avd-host-0` and `avd-host-1`, using Azure Portal → Virtual machines → host → Run command → RunPowerShellScript. The script sets the Cloud Kerberos ticket retrieval option, the Entra credential-key option, and FSLogix profile-container settings.

The source archive's first script block incorrectly uses `fslogix` as both storage account and file-share name. The appendix identifies the actual account as `marwanavd33`. The included script parameterizes the values and defaults to:

```powershell
$StorageAccountName = 'marwanavd33'
$FileShareName      = 'fslogix'
```

After configuration, restart both hosts during a suitable maintenance window and verify the profile path is `\\marwanavd33.file.core.windows.net\fslogix`.

### 20 · Test FSLogix profile persistence and isolation

Use separate test users. Sign in as User 1 on one host, create a desktop test file, sign out completely, and sign in to the other host. Confirm the file and profile settings persist. Repeat for User 2 and confirm that each user's profile remains isolated.

The source report marks VHDX creation and cross-host persistence as Pass. The selected screenshot set does not include a direct final VHDX/profile-container view, and an intermediate storage screenshot still shows identity-based access as unconfigured. Re-run the test on the live environment before using this as a production reference.

## Phase E — Session management and startup

### 21 · Compare breadth-first and depth-first load balancing

In the host pool's Properties:

- **Breadth-first:** new sessions are distributed across available hosts before one host is filled.
- **Depth-first:** new sessions are placed on the host with the most available capacity first, helping consolidate workloads.

The source test reports a depth-first result of 0 sessions on `avd-host-0` and 2 on `avd-host-1`; a selected screenshot shows that distribution. Re-run the test after changing the load-balancing mode and allowing the host pool to apply the new configuration.

### 22 · Test maximum session limit and drain mode

Set the maximum session limit to `1` for the limit test. Under depth-first, connect users until the first host reaches its limit and verify that another host is selected. Test drain mode by enabling it on a host, confirming that existing sessions can remain while new sessions are not placed there, then disabling drain mode after the test.

The archive includes a host-pool configuration capture showing Depth-first and a maximum session limit of 1.

### 23 · Enable Start VM on Connect

Enable Start VM on Connect in the host pool. At the `AVD-marwan` resource-group scope, assign the Azure Virtual Desktop service principal the `Desktop Virtualization Power On Contributor` role, following the current [Start VM on Connect documentation](https://learn.microsoft.com/en-us/azure/virtual-desktop/start-virtual-machine-connect).

The source report says a user connection powered on `avd-host-0` while `avd-host-1` stayed deallocated. The archive contains a role-assignment review capture with identifiers redacted, not a complete end-to-end live test recording.

## Phase F — Monitoring and autoscale

### 24 · Create a Log Analytics workspace

**Portal:** Log Analytics workspaces → Create.

Create `law-marwan-avd` in `AVD-marwan`, East US. Retention and ingestion incur costs; choose a retention period suitable for the test.

### 25 · Configure AVD diagnostic settings

Open the host pool → Diagnostic settings → Add diagnostic setting. The supplied capture shows diagnostic name `diag-marwan-avd`, the `allLogs` category group selected and `law-marwan-avd` chosen as the destination. Save the configuration and re-open it to verify it persisted.

### 26 · Test monitoring and investigate a connection issue

In Log Analytics, query AVD tables such as `WVDConnections` and `WVDErrors` over an appropriate time range. The source archive contains an initial `WVDErrors` query with no rows. The report describes this as ingestion delay; the result table leaves monitoring at Partial.

Do not treat an empty query as proof of a healthy environment. Confirm that diagnostic settings are saved, that the correct workspace and resource are selected, and that test sessions are generating events. Use the AVD Insights and current Log Analytics table guidance when expanding the monitoring design.

### 27 · Create the AVD scaling plan

Create a scaling plan for pooled hosts, using the Cairo time zone from the source guide. The written target is a weekday working-hours schedule, with ramp-up, peak, ramp-down and off-peak phases. The source material contains inconsistent plan names (`sp-avd-weekday` vs `sp-marwan-avd-weekday`) and schedule values, so choose one consistent name and record the exact values actually deployed.

The source's illustrative target schedule is:

| Phase | Target time | Intended capacity / behavior |
| --- | --- | --- |
| Ramp-up | 08:00 | Start enough hosts for the start of the workday; breadth-first |
| Peak | 09:00 | Maintain capacity for expected demand |
| Ramp-down | 17:00 | Reduce capacity; depth-first |
| Off-peak | 19:00 | 0% target capacity after sessions are safely handled |

These are source-guide values, not a verified final schedule. Azure's scaling-plan wizard requires the phase start times to be in chronological order. The archive includes a failed validation attempt and a final review screenshot that repeats on Sunday; the actual schedule must be corrected and verified.

### 28 · Test autoscaling and automatic deallocation

Use a controlled, low-risk test window. Observe session-host power states before and after each phase. Confirm that sessions are drained or handled according to the chosen ramp-down policy, then verify that deallocated hosts remain available to be started when the next work period begins.

Record exact timestamps, time zone, target capacity, session count and host power states. The source report marks autoscaling **In test**, so this repository does not claim a verified weekday schedule or a measured 70% invoice saving.

### 29 · Verify network security and final state

Before calling the lab complete, verify both session hosts have no public IP, the NSG is associated with `Subnet-AVD-marwa`, and `Deny-Inbound-RDP` denies TCP/3389. Also review the Azure Files Networking blade, Entra Kerberos state, share RBAC and directory ACLs. The original guide accidentally placed resource-group deletion instructions under this final verification step; teardown is moved to [`CLEANUP.md`](CLEANUP.md).

## Completion checklist

- [ ] Both session hosts are registered, healthy and Entra joined.
- [ ] Desktop and RemoteApp assignments are limited to the intended groups.
- [ ] Published RemoteApps match the documented final application list.
- [ ] Azure Files Networking is restricted to the intended subnet.
- [ ] Microsoft Entra Kerberos is enabled and required tenant consent is complete.
- [ ] Share-level RBAC and directory ACLs are verified separately.
- [ ] FSLogix profile VHDX creation, persistence and isolation are re-tested.
- [ ] Session limit, drain mode and Start VM on Connect are verified.
- [ ] Diagnostic events are visible in Log Analytics.
- [ ] Scaling plan schedule matches the intended workdays and observed host power states.
- [ ] NSG rule is active and associated with the session-host subnet.
- [ ] Evidence is saved and resources are deleted when the lab is no longer needed.
