# HPL comparison: ASPIRE 2A vs Raspberry Pi 4B (1 node, 4 cores, 2 × 2 grid)

Recorded 9 December 2026. Updated 9 December 2026 with the revised Raspberry Pi results (case 2 rerun at N = 19600, NB = 196; temperatures and throttle check added).

## Summary

- Both systems ran HPL on **1 node, 4 cores, P × Q = 2 × 2** with the same HPL settings (T/V code `WR01R2C4`). All three cases now use **identical N and NB** on both systems.
- Rpeak for both is taken at the **default clock**: ASPIRE 2A at its 2.0 GHz base clock, the Pi at 1.8 GHz.
- **Rpeak ratio (ASPIRE ÷ Pi) = 4.4×** (128.0 vs 28.8 GFLOPS).
- **Rmax ratio (ASPIRE ÷ Pi) = 11.9–12.1×**. Best vs best (NB = 196) is **12.1×** (193.8 vs 16.03 GFLOPS).
- **Rmax / Rpeak:** Pi **52–56%**. ASPIRE **142–151%**, which is above 100% because its 4 cores boosted well past the 2.0 GHz base clock (see *Why ASPIRE is above 100%*).

## Rpeak

Rpeak = cores × clock × double-precision FLOPs per cycle per core.

| | CPU | Cores | Default clock | FLOPs / cycle / core | Rpeak (GFLOPS) |
|---|---|---|---|---|---|
| ASPIRE 2A | AMD EPYC 7713 (Zen 3) | 4 | 2.0 GHz (base) | 16 | 4 × 2.0 × 16 = **128.0** |
| Raspberry Pi 4B | Broadcom BCM2711 (Cortex-A72) | 4 | 1.8 GHz | 4 | 4 × 1.8 × 4 = **28.8** |
| **Ratio (ASPIRE ÷ Pi)** | | | 1.1× | 4× | **4.4×** |

- **Zen 3 (16 FLOPs/cycle):** two 256-bit FMA units × 4 doubles × 2 FLOPs per FMA.
- **Cortex-A72 (4 FLOPs/cycle):** one 128-bit FMA per cycle × 2 doubles × 2 FLOPs per FMA (confirmed on the Arm Community HPC forum).

## Rmax and ratios

| Case | N | NB | Pi time (s) | ASPIRE time (s) | Pi Rmax (GFLOPS) | ASPIRE Rmax (GFLOPS) | **Rmax ratio** | **Rpeak ratio** | Pi Rmax / Rpeak | ASPIRE Rmax / Rpeak |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 19456 | 128 | 325.49 | 26.93 | 15.086 | 182.4 | **12.1×** | **4.4×** | 52.4% | 142.5% |
| 2 | 19600 | 196 | 313.24 | 25.91 | 16.027 | 193.8 | **12.1×** | **4.4×** | 55.6% | 151.4% |
| 3 | 19456 | 256 | 315.99 | 26.48 | 15.540 | 185.4 | **11.9×** | **4.4×** | 54.0% | 144.9% |

- **All three cases are like-for-like:** N and NB match on both systems.
- **Why case 2 uses N = 19600:** 19600 = 196 × 100, a whole multiple of NB, so every block is full. Cases 1 and 3 use 19456 = 128 × 152 = 256 × 76.
- **Best NB:** NB 196 was the fastest on both systems.
- **Note on the Pi's Word file:** its case 2 table says NB 192 / N 19456, but the HPL output screenshot shows NB 196 / N 19600. The screenshot values are used here, and they are the only ones consistent with 313.24 s giving 16.027 GFLOPS.

### Per core

| | Rpeak per core (GFLOPS) | Rmax per core, case 1 (GFLOPS) |
|---|---|---|
| ASPIRE 2A | 32.0 | 45.6 |
| Raspberry Pi 4B | 7.2 | 3.8 |
| **Ratio** | **4.4×** | **12.1×** |

## Why ASPIRE is above 100%

- **Boosted clock:** ASPIRE's Rmax is higher than its base-clock Rpeak. Only 4 of the node's 128 cores were busy, so they boosted to a measured **3.54–3.62 GHz** during the solve, not 2.0 GHz.
- **When base clock fits:** base-clock Rpeak is the official figure, the one the TOP500 list uses. It is the right efficiency yardstick for a full-node run, not for 4 cores.
- **Measured-clock reference:** at the measured clock, ASPIRE's Rpeak is 226.4–231.8 GFLOPS. That gives an Rpeak ratio of **7.9–8.0×**, ASPIRE efficiency of **80–85%**, and the same Rmax ratio of about 12×.

## Why the Rmax ratio (12×) is bigger than the Rpeak ratio (4.4×)

- **Higher clock:** ASPIRE's 4 cores ran at about 3.6 GHz, roughly 2× the Pi's 1.8 GHz. The default-clock Rpeak doesn't count this.
- **Higher efficiency:** ASPIRE turned more of its peak into real throughput (about 81% at its measured clock, against about 54% for the Pi). The 4 cores had the node's large caches and memory bandwidth to themselves, and OpenBLAS used tuned Zen 3 kernels.

## Test setup

| | ASPIRE 2A | Raspberry Pi 4B |
|---|---|---|
| Node | `x1001c4s7b0n1`, whole node reserved (PBS job 26438609) | compute node 1 (picluster-node01) |
| Cores used | 4 of 128 (pinned to CPUs 0–3), 1 thread per rank | 4 of 4 |
| HPL | netlib HPL 2.3, OpenBLAS 0.3.34, MPICH 5.0.2 | not yet recorded |
| HPL settings | `WR01R2C4` (Pi settings) | `WR01R2C4` |
| Accuracy check | all 3 cases PASSED (residual ≈ 2.2–2.5e-03) | PASSED line not visible in the screenshots |
| Cooling between cases | none (idle node sits at about 50 °C) | cooled to 40 °C before each test |
| CPU temperature during run | about 50 → 70 °C (start → end) | max 72.1 / 71.1 / 76.0 °C, average 68.5 / 66.9 / 71.8 °C (cases 1 / 2 / 3) |
| Throttling | none seen (clock 3.54–3.62 GHz measured) | none ("Throttle? No" for all three cases) |

Both systems used the same HPL input settings:

| Parameter | Value | Parameter | Value |
|---|---|---|---|
| PMAP | row-major | BCAST | 1ringM |
| P × Q | 2 × 2 | DEPTH | 0 |
| PFACT | Crout | SWAP | binary-exchange |
| NBMIN | 4 | L1, U | transposed |
| NDIV | 2 | EQUIL | yes |
| RFACT | Right | ALIGN | 4 doubles |

## Caveats

- **Pi clock:** the Pi reported no throttling and a peak temperature of 76.0 °C, below the Pi 4B's 80 °C soft-throttle point, so it is fair to assume it held 1.8 GHz and that its Rpeak of 28.8 GFLOPS stands.
- **Still to check on the Pi:**
  - BLAS library: `ldd ./xhpl | grep -i blas`
  - Accuracy check: the PASSED line in the full HPL output (the screenshots end before it)
- **4-core comparison only:** this compares 4 cores with 4 cores, not the whole machines. A full ASPIRE 2A node (128 cores × 2.0 GHz × 16) has an Rpeak of 4096 GFLOPS, which is **142×** the Pi's 28.8 GFLOPS.

## Sources

- ASPIRE 2A results: `README.md` in `/scratch/users/astar/ares/stuleehs/hpl` (copy in `~/hpl_benchmark/README.md`)
- Raspberry Pi results: `HPL_Benchmark_Comparison.docx`, updated version (test results 1–3 and HPL output screenshots)
- Cortex-A72 FLOPs per cycle: [Arm Community, Cortex-A72 maximum theoretical Linpack performance R_peak](https://community.arm.com/support-forums/f/high-performance-computing-forum/47220/cortex-a72-maximum-theoretical-linpack-performance-r_peak/176269)
