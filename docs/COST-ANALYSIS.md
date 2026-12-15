# Cost analysis — illustrative compute model

The supplied lab report models the cost difference between leaving two session hosts running all month and deallocating them outside the assumed working window. The calculation is intentionally limited to VM compute.

## Source assumptions

| Input | Value |
| --- | ---: |
| Session hosts | 2 |
| VM size | `Standard_D2as_v5` |
| Month length | 730 hours |
| Working-hours assumption | 22 days × 10 hours = 220 hours per host |
| Illustrative compute rate | `$0.19 / VM-hour` |

## Comparison

| Model | Calculation | Illustrative compute / month |
| --- | --- | ---: |
| No autoscaling | 2 × 730 × $0.19 | `$277.40` (reported as about `$277`) |
| Work-hours only | 2 × 220 × $0.19 | `$83.60` (reported as about `$84`) |

The implied reduction in this compute-only model is approximately 70%.

## What is excluded

- Managed OS disks and any additional disks.
- Azure Files storage capacity, provisioned performance and transactions.
- Log Analytics data ingestion and retention.
- Network egress, NAT/firewall/private networking services if added.
- Licensing, support plans, taxes and subscription-specific discounts.
- Costs caused by failed scaling, longer sessions, minimum host capacity or user demand outside the assumed window.

Deallocating a VM stops the compute meter; it does not delete the OS disk, profile storage or monitoring data. Therefore the total environment cost does not fall to zero when hosts are deallocated.

## Use current pricing before budgeting

`$0.19/VM-hour` is the source report's illustrative rate, not a verified current Azure price. Rates vary by region, agreement, operating-system entitlement and purchase option. Recalculate using the [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/) with the intended region and actual VM/OS configuration before approving a budget.

## Production cost controls

- Size hosts using real CPU, memory and user-session telemetry.
- Test the scaling schedule against observed demand and connection times.
- Use the lowest profile-storage tier that meets measured IOPS and latency needs.
- Set Log Analytics retention and ingestion controls deliberately.
- Tag resources and delete the lab when evidence capture is complete.
