# STREAM results: one ASPIRE 2A node and one Raspberry Pi 4 node

STREAM 5.10, built with GCC 14.2.0 on both machines. Best Rate in MB/s, **average (mean) of 3 runs** per thread count on both machines.
- **Raspberry Pi 4** (node01, job 435): 4 × Cortex-A72 at 1.8 GHz, 8 GB LPDDR4-3200; 20,000,000-element arrays; `OMP_PROC_BIND=true`.
- **ASPIRE 2A**: 2 × AMD EPYC 7713 (128 cores); 400,000,000-element arrays; `OMP_PLACES=cores`, `OMP_PROC_BIND=spread`. Run 1 in PBS job 26442005 (9 Dec 2026), runs 2–3 in job 26492815 (14 Dec 2026, a different node). All 24 runs printed "Solution Validates".

| Machine | Threads | Copy (MB/s) | Scale (MB/s) | Add (MB/s) | Triad (MB/s) |
|---|---:|---:|---:|---:|---:|
| Raspberry Pi 4 | 1 | 5,705.7 | 5,725.2 | 5,032.2 | 5,008.8 |
| Raspberry Pi 4 | 2 | 5,001.7 | 4,889.5 | 4,535.3 | 4,521.2 |
| Raspberry Pi 4 | 4 | 4,091.0 | 4,277.1 | 3,958.9 | 3,956.3 |
| ASPIRE 2A | 1 | 41,472.6 | 26,084.4 | 28,867.1 | 28,884.2 |
| ASPIRE 2A | 2 | 82,463.8 | 52,011.5 | 57,217.2 | 57,350.9 |
| ASPIRE 2A | 4 | 163,802.0 | 104,225.6 | 113,951.0 | 114,531.4 |
| ASPIRE 2A | 8 | 320,588.3 | 206,935.4 | 222,283.1 | 223,679.6 |
| ASPIRE 2A | 16 | 345,041.1 | 240,285.2 | 253,406.2 | 259,427.5 |
| ASPIRE 2A | 32 | 336,154.4 | 236,069.7 | 254,065.9 | 257,405.2 |
| ASPIRE 2A | 64 | 331,910.6 | 229,109.0 | 247,494.7 | 250,084.9 |
| ASPIRE 2A | 128 | 227,916.6 | 217,477.9 | 246,594.9 | 244,341.8 |

## Ratio comparison: ASPIRE 2A ÷ Raspberry Pi 4

Both are the average (mean) of 3 runs.

### 1 thread vs 1 thread

| Kernel | Pi 4 (MB/s) | ASPIRE 2A (MB/s) | ASPIRE ÷ Pi |
|---|---:|---:|---:|
| Copy | 5,705.7 | 41,472.6 | 7.3× |
| Scale | 5,725.2 | 26,084.4 | 4.6× |
| Add | 5,032.2 | 28,867.1 | 5.7× |
| **Triad** | **5,008.8** | **28,884.2** | **5.8×** |

### 4 threads vs 4 threads

| Kernel | Pi 4 (MB/s) | ASPIRE 2A (MB/s) | ASPIRE ÷ Pi |
|---|---:|---:|---:|
| Copy | 4,091.0 | 163,802.0 | 40.0× |
| Scale | 4,277.1 | 104,225.6 | 24.4× |
| Add | 3,958.9 | 113,951.0 | 28.8× |
| **Triad** | **3,956.3** | **114,531.4** | **28.9×** |

4 threads is the whole Pi node but only 4 of ASPIRE's 128 cores. Triad and Add are the fair figures: Copy is inflated by GCC's use of `memcpy`, and Scale is penalised by write-allocate traffic that STREAM doesn't count.
