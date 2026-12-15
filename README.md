<p align="center">
  <img src="images/banner.png" alt="Microsoft Azure Virtual Desktop" width="100%">
</p>

# Azure Virtual Desktop — Pooled Desktops, FSLogix & Autoscale

![Microsoft Azure](https://img.shields.io/badge/Microsoft-Azure-0078D4?style=flat-square&logo=microsoftazure&logoColor=white)
![Azure Virtual Desktop](https://img.shields.io/badge/Azure-Virtual%20Desktop-0078D4?style=flat-square&logo=microsoftazure&logoColor=white)
![Windows 11](https://img.shields.io/badge/Windows-11%20Enterprise%20Multi--session-0078D4?style=flat-square&logo=windows11&logoColor=white)
![FSLogix](https://img.shields.io/badge/Profiles-FSLogix-50E6FF?style=flat-square)
![Steps](https://img.shields.io/badge/steps-29-50E6FF?style=flat-square)
![Screenshots](https://img.shields.io/badge/screenshots-12-50E6FF?style=flat-square)

Two Windows 11 Enterprise multi-session hosts in a **pooled Azure Virtual Desktop** host pool, joined to **Microsoft Entra ID** and publishing both a full desktop and RemoteApps to separate user groups. User profiles are designed to roam through **FSLogix on Azure Files**. The lab also covers host-pool load balancing, session limits, Start VM on Connect, Log Analytics diagnostics and a power-management scaling plan.

The supplied report records successful desktop, session-placement and profile tests, while monitoring remains **Partial** and autoscaling remains **In test**. Conflicting screenshots are documented rather than silently treated as proof.

**Read it as a document:** open [`the visual guide`](docs/index.html). One self-contained HTML page, dark Azure styling, a custom architecture diagram and a curated evidence gallery. No build step or external front-end dependencies.

---

## Architecture

<p align="center">
  <img src="images/architecture.svg" alt="Azure Virtual Desktop pooled architecture" width="100%">
</p>

```text
Users / Windows App
        │
        ▼
Microsoft Entra ID ── security groups
        │
        ▼
AVD Workspace ── Desktop Application Group
        │         └─ RemoteApp Application Group
        ▼
Pooled Host Pool: hp-avd-marwan
        ├── avd-host-0 ── Windows 11 Enterprise multi-session
        └── avd-host-1 ── Windows 11 Enterprise multi-session
                 │
                 ├── FSLogix profile VHDX ── Azure Files / fslogix
                 ├── Diagnostics ──────────── Log Analytics
                 └── Power state ──────────── AVD Scaling Plan
```

AVD authenticates users, checks their application-group assignments, and brokers sessions to the pooled hosts. The session hosts have no public IP in the documented configuration. AVD uses reverse-connect transport, so the hosts establish outbound connections to the AVD service rather than accepting an inbound RDP connection from the client. See [Microsoft's network connectivity guidance](https://learn.microsoft.com/en-us/azure/virtual-desktop/network-connectivity).

## What this project demonstrates

- **Pooled session hosts.** Two `Standard_D2as_v5` Windows 11 Enterprise multi-session VMs in one host pool.
- **Cloud identity.** Microsoft Entra joined session hosts, without deploying an Active Directory domain controller.
- **Separate user entitlements.** Full Desktop and RemoteApp groups, assigned to different Entra security groups.
- **Roaming user profiles.** FSLogix containers stored on an Azure Files share, using Microsoft Entra Kerberos in the intended design.
- **Host-pool behavior.** Breadth-first and depth-first load balancing, maximum session limits and drain mode.
- **On-demand compute.** Start VM on Connect and an AVD power-management scaling plan.
- **Operations.** Diagnostic settings and a Log Analytics workspace for AVD events.
- **Network hardening.** Private session hosts and a reported subnet NSG deny rule for inbound TCP/3389, added after the initial host deployment.
- **Honest validation.** Monitoring is Partial; autoscaling remains In test; differences between the report and screenshots are called out.

## Environment

| Component | Configuration |
| --- | --- |
| Azure region | East US |
| Resource group | `AVD-marwan` |
| VNet | `VNet-marwa-AVD` — `10.10.0.0/16` |
| Session-host subnet | `Subnet-AVD-marwa` — `10.10.1.0/24` |
| Network security group | `nsg-avd-marwan` |
| Host pool | `hp-avd-marwan` — Pooled |
| Session hosts | `avd-host-0`, `avd-host-1` |
| VM size | `Standard_D2as_v5` |
| Operating system | Windows 11 Enterprise multi-session (exact image build not recorded) |
| Join type | Microsoft Entra ID |
| Workspace | `ws-avd-marwan` |
| RemoteApp group | `ag-avd-marwan-remoteapp` |
| Storage account / share | `marwanavd33` / `fslogix` — 50 GiB share |
| Log Analytics workspace | `law-marwan-avd` |
| Scaling plan | `sp-marwan-avd-weekday` in the final review screenshot |

The source archive uses slightly different names for the scaling plan in different places. The table reflects the final review screenshot; the exact live resource name should be checked before reproducing the environment.

## Phases

| Phase | What it covers | Status in the source report |
| --- | --- | --- |
| A · Foundation | Subscription, Entra groups, resource group, VNet, subnet, NSG and Storage service endpoint | ✅ Completed |
| B · AVD deployment | Pooled host pool, two Entra-joined hosts, VM login permission and workspace | ✅ Completed |
| C · User experience | Desktop and RemoteApp application groups, assignments and user separation | ✅ Reported pass; app-list discrepancy remains |
| D · Profiles | Azure Files, Entra Kerberos, share RBAC/ACLs, FSLogix and roaming profile tests | ✅ Reported pass; final Kerberos/VHDX evidence needs recheck |
| E · Session operations | Load balancing, session limit, drain mode and Start VM on Connect | ✅ Reported pass |
| F · Monitoring and autoscale | Log Analytics, diagnostic settings and scaling plan | ⚠️ Monitoring Partial; autoscaling In test |
| G · Security closeout | No public IPs, NSG TCP/3389 deny and subnet association | ✅ Reported pass; final rule/association screenshot is missing |

## The 29 steps

<details>
<summary><b>01 · Verify the Azure subscription</b></summary>

Confirm the intended subscription is Active and that your account has permission to create resources and assign the required RBAC roles. Keep subscription IDs out of screenshots and the repository.
</details>

<details>
<summary><b>02 · Create the Microsoft Entra security groups</b></summary>

Create `AVD-task-All-Users`, `AVD-task-Desktop-Users`, `AVD-task-RemoteApp-Users` and `AVD-task-Storage-Admins` as Security groups with Assigned membership. Use separate test users for Desktop and RemoteApp.
</details>

<details>
<summary><b>03 · Create the resource group</b> — <code>AVD-marwan</code></summary>

Create the project resource group in East US. The lab resources are grouped here to simplify RBAC scoping, cost review and cleanup.
</details>

<details>
<summary><b>04 · Create the virtual network and subnet</b></summary>

Create `VNet-marwa-AVD` (`10.10.0.0/16`) and `Subnet-AVD-marwa` (`10.10.1.0/24`) in `AVD-marwan`. The session hosts use private addresses in this subnet.
</details>

<details>
<summary><b>05 · Create the Network Security Group</b></summary>

Create `nsg-avd-marwan` with `Deny-Inbound-RDP`: TCP, destination port `3389`, source Any, action Deny, priority `100`. Associate the NSG with the session-host subnet. The source report says this was added late in the build.
</details>

<details>
<summary><b>06 · Enable the Microsoft.Storage service endpoint</b></summary>

Enable `Microsoft.Storage` on `Subnet-AVD-marwa`. This is paired with the storage account's selected-network rule in a later step; the endpoint alone is not a complete access restriction.
</details>

<details>
<summary><b>07 · Create the pooled host pool and two session hosts</b></summary>

Create `hp-avd-marwan` as a Pooled host pool in East US. Deploy `avd-host-0` and `avd-host-1` using Windows 11 Enterprise multi-session, `Standard_D2as_v5`, Standard SSD, Microsoft Entra join, and no public inbound ports or public IPs.
</details>

<details>
<summary><b>08 · Verify session hosts and assign VM login permissions</b></summary>

Confirm both hosts are registered and healthy. Assign `Virtual Machine User Login` to `AVD-task-All-Users` at the `AVD-marwan` resource-group scope.
</details>

<details>
<summary><b>09 · Create the workspace and assign Desktop users</b></summary>

Create `ws-avd-marwan`, associate the host pool's Desktop Application Group, and assign `AVD-task-Desktop-Users` to that application group.
</details>

<details>
<summary><b>10 · Test full-desktop access</b></summary>

Sign in to Windows App as the two Desktop test users and confirm that each receives the published full desktop. Check their sessions in the host pool.
</details>

<details>
<summary><b>11 · Create the RemoteApp application group</b></summary>

Create `ag-avd-marwan-remoteapp` as a RemoteApp group on `hp-avd-marwan` and associate it with `ws-avd-marwan`.
</details>

<details>
<summary><b>12 · Publish two sample applications</b></summary>

The written guide specifies Notepad (`notepad.exe`) and Paint (`mspaint.exe`). The captured application list shows Notepad and Task Manager instead, so the actual published list must be rechecked before claiming the Paint test passed.
</details>

<details>
<summary><b>13 · Assign RemoteApp users</b></summary>

Assign `AVD-task-RemoteApp-Users` to `ag-avd-marwan-remoteapp`. Keep Desktop and RemoteApp assignments separate.
</details>

<details>
<summary><b>14 · Test RemoteApp access and user separation</b></summary>

Sign in as RemoteApp users, confirm the intended applications appear and launch, then sign in as a Desktop user and verify the user receives the full desktop instead of the RemoteApp-only set.
</details>

<details>
<summary><b>15 · Create the Azure Storage account and file share</b></summary>

Create StorageV2 account `marwanavd33` (or another globally unique name) using Standard/LRS in East US. Create the `fslogix` Azure Files share with a 50 GiB quota; secure transfer and TLS 1.2 are enabled, anonymous blob access is disabled.
</details>

<details>
<summary><b>16 · Restrict Azure Files network access</b></summary>

Set the storage account to allow access from selected networks and add `VNet-marwa-AVD` / `Subnet-AVD-marwa`. The source screenshots conflict on the final network mode; verify the live Networking blade.
</details>

<details>
<summary><b>17 · Enable Microsoft Entra Kerberos for Azure Files</b></summary>

Enable Microsoft Entra Kerberos under the storage account's identity-based access configuration and grant the required tenant admin consent. One supplied screenshot still shows Disabled, while the report says the consent issue was later fixed.
</details>

<details>
<summary><b>18 · Assign Azure Files permissions</b></summary>

Assign `Storage File Data SMB Share Contributor` to `AVD-task-All-Users` and `Storage File Data SMB Share Elevated Contributor` to `AVD-task-Storage-Admins`. Configure directory/file ACLs separately using the Azure portal's Manage access experience where supported for cloud-only identities.
</details>

<details>
<summary><b>19 · Configure FSLogix on both session hosts</b></summary>

Run [`Configure-FSLogix.ps1`](scripts/Configure-FSLogix.ps1) on each host. It uses the correct lab path `\\marwanavd33.file.core.windows.net\fslogix`; the first script block in the source guide accidentally used the share name as the storage-account name.
</details>

<details>
<summary><b>20 · Test FSLogix profile persistence and isolation</b></summary>

Sign in as User 1 on one host, create a test file, sign out and connect to the other host. Confirm that the file persists and that User 2's profile remains separate. The source report records Pass; direct final VHDX evidence is missing from the selected screenshot set.
</details>

<details>
<summary><b>21 · Compare breadth-first and depth-first load balancing</b></summary>

Breadth-first spreads new sessions across the pool; depth-first fills one host before using another. The depth-first screenshot shows 0 sessions on `avd-host-0` and 2 on `avd-host-1`.
</details>

<details>
<summary><b>22 · Test maximum session limit and drain mode</b></summary>

Set the maximum session limit to 1, verify that new sessions are sent to another host when the first reaches its limit, and test enabling/disabling drain mode for a session host.
</details>

<details>
<summary><b>23 · Enable Start VM on Connect</b></summary>

Enable Start VM on Connect and assign the Azure Virtual Desktop service principal `Desktop Virtualization Power On Contributor` at a scope containing the session-host VMs. The source report says a deallocated host powered on after a user connection.
</details>

<details>
<summary><b>24 · Create the Log Analytics workspace</b></summary>

Create `law-marwan-avd` in East US. Choose retention carefully because ingestion and retention can incur costs.
</details>

<details>
<summary><b>25 · Configure AVD diagnostic settings</b></summary>

Configure the host pool diagnostic setting and send `allLogs` to `law-marwan-avd`. Re-open the setting to verify that it was saved.
</details>

<details>
<summary><b>26 · Test monitoring and investigate a connection issue</b></summary>

Query `WVDConnections` and `WVDErrors` after generating test sessions. The initial `WVDErrors` query returned no rows, so the source report leaves monitoring at Partial.
</details>

<details>
<summary><b>27 · Create the AVD scaling plan</b></summary>

Create and assign a power-management scaling plan for the pooled host pool. The written target uses Cairo time and weekday ramp-up, peak, ramp-down and off-peak phases; plan names and phase values differ across the source material.
</details>

<details>
<summary><b>28 · Test autoscaling and automatic deallocation</b></summary>

Observe the actual host power states at phase boundaries and record timestamps, time zone and session counts. Autoscaling remains In test: the final review screenshot shows a Sunday repeat rather than the intended weekdays.
</details>

<details>
<summary><b>29 · Verify network security and final state</b></summary>

Confirm no public IPs, the TCP/3389 deny rule and subnet NSG association, Azure Files network access, Entra Kerberos and share permissions. Resource-group deletion was mistakenly placed inside this step in the source guide; cleanup is separated into [`docs/CLEANUP.md`](docs/CLEANUP.md).
</details>

## Evidence

| Test | Result recorded in the source report | Status |
| --- | --- | :---: |
| Host-pool deployment | Two session hosts registered and Available | ✅ Pass |
| Microsoft Entra join | Both hosts joined; no domain controller | ✅ Pass |
| Full Desktop | Both Desktop-assigned users received a session | ✅ Pass |
| RemoteApp | Two app-assigned users saw the published applications | ✅ Pass* |
| User separation | Desktop and RemoteApp users saw different resources | ✅ Pass |
| Two sessions on one host | Two concurrent sessions with the limit at 2 | ✅ Pass |
| Breadth-first / depth-first | One session on each host / 0 on host 0 and 2 on host 1 | ✅ Pass |
| Maximum session limit | Limit of 1 routed another session to the other host | ✅ Pass |
| FSLogix container / persistence | VHDX created and a profile test file persisted across hosts | ✅ Pass* |
| Start VM on Connect | A deallocated host powered on after a connection request | ✅ Pass* |
| No public RDP | No public IPs and TCP/3389 deny rule reported on the subnet | ✅ Pass* |
| Monitoring | Diagnostic setting configured; initial `WVDErrors` query was empty | ⚠️ Partial |
| Autoscaling | Plan configured and associated; runtime verification remained open | ⏳ In test |

`*` The source report records Pass, but the selected screenshots do not independently prove every part of the result. See [TEST-RESULTS.md](docs/TEST-RESULTS.md) for the evidence matrix and required rechecks.

## Screenshots

Twelve screenshots were selected from the supplied archive. Browser chrome was cropped and visible identifiers were blurred where necessary. Duplicates, unrelated screens and failed intermediate captures were excluded.

| | |
| --- | --- |
| ![Entra security groups](images/evidence/entra-security-groups.jpg)<br>**Microsoft Entra groups** — Desktop, RemoteApp and storage-admin groups. | ![Windows App desktop resource](images/evidence/windows-app-desktop-resource.jpg)<br>**Published desktop** — user-facing Windows App resource card. |
| ![RemoteApp application list](images/evidence/remoteapp-published-apps.jpg)<br>**RemoteApp group** — capture shows Notepad and Task Manager, not Paint. | ![Azure Files selected network access](images/evidence/azure-files-selected-network.jpg)<br>**Azure Files networking** — selected-network access and one VNet shown. |
| ![Azure Files RBAC role](images/evidence/azure-files-rbac-role-selection.jpg)<br>**Share RBAC setup** — Elevated Contributor selected for storage admins; review-stage capture. | ![Depth-first session distribution](images/evidence/depth-first-session-host-distribution.jpg)<br>**Depth-first result** — 0 sessions on host 0; 2 on host 1. |
| ![Host pool session limit](images/evidence/host-pool-session-limit.jpg)<br>**Session limit** — depth-first with maximum session limit 1. | ![Start VM on Connect role](images/evidence/start-vm-on-connect-role-review.jpg)<br>**Start VM on Connect RBAC** — service-principal role review with IDs redacted. |
| ![Log Analytics workspace](images/evidence/log-analytics-workspace-review.jpg)<br>**Log Analytics** — `law-marwan-avd` workspace creation review. | ![AVD diagnostic setting](images/evidence/avd-diagnostic-setting-review.jpg)<br>**Diagnostics** — `allLogs` and the Log Analytics destination selected. |
| ![Log Analytics query result](images/evidence/log-analytics-empty-query-result.jpg)<br>**Monitoring** — no rows returned for the chosen time range. | ![Scaling plan review](images/evidence/scaling-plan-review-sunday-evidence.jpg)<br>**Scaling plan** — assigned and enabled, but repeats on Sunday. |

## Prerequisites

- An Azure subscription with permission to deploy AVD, session-host VMs, Azure Files and Log Analytics, and to assign the required RBAC roles.
- A Microsoft Entra tenant and test accounts for the four lab groups.
- Permission from an appropriately privileged tenant administrator to grant the consent required by the Azure Files Entra Kerberos setup.
- Current supported Windows 11 Enterprise multi-session image and a VM size available in the selected region.
- A local Git installation and GitHub account to publish the repository.

## Publish as a site (GitHub Pages)

1. Create an empty GitHub repository named `Azure-Virtual-Desktop`.
2. Push this folder to the repository's `main` branch.
3. Settings → Pages → Source: **Deploy from a branch** → Branch: `main`, folder `/docs`.
4. The visual guide will be served from `https://<user>.github.io/Azure-Virtual-Desktop/` after Pages deployment finishes.

See [`docs/PUBLISH.md`](docs/PUBLISH.md) for the Git commands and suggested repository settings.

## What this repository does not claim

- The RemoteApp screenshot does not prove that Paint was published; it shows Task Manager instead.
- The final enabled state of Microsoft Entra Kerberos is not directly visible in the selected evidence.
- The selected screenshots do not directly prove the final FSLogix VHDX state or cross-host profile persistence.
- The selected screenshots do not show the final NSG deny rule and subnet association together.
- The final scaling-plan screenshot shows a Sunday repeat, while the intended schedule is described as weekdays. Autoscaling remains In test.
- The estimated 70% compute reduction is illustrative, not a measured Azure invoice. The source rate excludes disks, Azure Files, Log Analytics, network and licensing costs.
- This is a lab-scale demonstration, not a production-ready AVD landing zone. Production requires measured sizing, image lifecycle, outbound network controls, monitoring/alerting, profile-storage capacity planning, backup and access reviews.

## Repository structure

```text
.
├── README.md
├── .gitignore
├── images/
│   ├── banner.png
│   ├── architecture.svg
│   └── evidence/                  # 12 selected, redacted screenshots
├── docs/
│   ├── index.html                 # visual project guide / GitHub Pages
│   ├── IMPLEMENTATION.md          # detailed 29-step runbook
│   ├── TEST-RESULTS.md            # result matrix and evidence gaps
│   ├── TROUBLESHOOTING.md         # issues and diagnostic notes
│   ├── COST-ANALYSIS.md           # illustrative compute model
│   ├── CLEANUP.md                 # teardown procedure
│   ├── REFERENCES.md              # official Microsoft documentation
│   ├── GITHUB-METADATA.md         # repository description and topics
│   └── PUBLISH.md                 # GitHub upload and Pages setup
└── scripts/
    └── Configure-FSLogix.ps1      # corrected, parameterized configuration
```

## References

- [Azure Virtual Desktop documentation](https://learn.microsoft.com/en-us/azure/virtual-desktop/)
- [Microsoft Entra joined session hosts](https://learn.microsoft.com/en-us/azure/virtual-desktop/azure-ad-joined-session-hosts)
- [AVD network connectivity](https://learn.microsoft.com/en-us/azure/virtual-desktop/network-connectivity)
- [Start VM on Connect](https://learn.microsoft.com/en-us/azure/virtual-desktop/start-virtual-machine-connect)
- [Autoscale scaling plans](https://learn.microsoft.com/en-us/azure/virtual-desktop/autoscale-scaling-plan)
- [FSLogix profile containers](https://learn.microsoft.com/en-us/fslogix/concepts-container-types)
- [Microsoft Entra Kerberos for Azure Files](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-identity-auth-hybrid-identities-enable)
- [Azure Files authorization and access control](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-authorization-overview)
- [Azure Virtual Desktop diagnostics to Log Analytics](https://learn.microsoft.com/en-us/azure/virtual-desktop/diagnostics-log-analytics)

---

Built from the supplied lab guide and screenshot archive. The repository intentionally distinguishes reported results from what the selected evidence independently shows.
