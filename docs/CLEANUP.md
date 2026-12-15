# Cleanup and cost-stop procedure

This lab creates billable compute, disks, Azure Files storage and monitoring resources. Save the evidence and test results first, then remove resources in a controlled order.

## Before deletion

- Save the selected screenshots and any final test output.
- Record the final state of the scaling plan, NSG and Azure Files networking.
- Sign out active AVD sessions and confirm no test user is relying on the lab.
- Do not export or commit passwords, storage keys, tenant IDs, subscription IDs or object IDs.

## Recommended cleanup order

The source lab places resource-group deletion instructions under its final network-verification step. This repository separates teardown from verification. For this isolated lab, the simplest cleanup is to delete the entire resource group after evidence is saved.

1. Open Azure Portal → Resource groups → `AVD-marwan`.
2. Review the resource list and confirm it contains only resources created for this lab.
3. Delete the resource group.
4. Enter `AVD-marwan` when prompted and confirm.
5. Wait for deletion to complete.
6. Re-open Resource groups and confirm `AVD-marwan` no longer exists.
7. Review Cost Management after billing data has had time to update; charges can lag resource deletion.

## If the resource group contains unrelated resources

Do **not** delete the entire group. Remove only the lab resources after confirming dependencies:

- AVD scaling plan and host-pool assignment.
- Workspace and application groups.
- Host pool and session hosts.
- Log Analytics workspace (only if dedicated to this lab).
- Storage account and `fslogix` file share (after confirming the profile data is disposable or backed up).
- NSG, VNet and subnet (after AVD and storage dependencies are removed).

The storage account contains profile data. Verify that no profile or test data must be retained before deleting it.

## Final cost check

After deletion, inspect Cost Management / Cost Analysis for Virtual Machines, Managed Disks, Storage and Log Analytics. Billing records can appear after the resources have been removed, so a residual recent charge does not automatically mean deletion failed. Confirm there are no remaining lab resources before treating the environment as fully cleaned up.
