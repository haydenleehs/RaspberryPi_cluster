# HPCG results: ASPIRE 2A vs the Raspberry Pi 4 cluster

HPCG 3.1 reference code on both machines: the same tarball and patch (SHA-256 checked), GCC 14.2.0, `-O3 -ffast-math -ftree-vectorize -fopenmp` plus a flag tuning for each CPU, the same `hpcg.dat` (104 × 104 × 104 per rank, 1800 s), 1 thread per rank, ranks pinned to cores 0–3, nodes reserved exclusively. One run per layout on each machine; every run says "HPCG result is VALID".

- **ASPIRE 2A:** 2 × AMD EPYC 7713 (128 cores) per node, `-march=znver3`, Cray MPICH 8.1.15, Slingshot network. PBS jobs 26449328 and 26449329, 10 Dec 2026.
- **Raspberry Pi 4:** 4 × Cortex-A72 at 1.8 GHz, 8 GB LPDDR4 (node01, node02), `-mcpu=cortex-a72`, Open MPI 5.0.7, Gigabit Ethernet. Slurm, 14 Dec 2026.

GFLOP/s is HPCG's official rating ("HPCG result is VALID with a GFLOP/s rating of="); higher is faster.

## 1. Main comparison (GFLOP/s)

| Layout | ASPIRE 2A | Raspberry Pi 4 | ASPIRE ÷ Pi |
|---|---:|---:|---:|
| 1 core | 3.053 | 0.400 | **7.6×** |
| 4 cores, 1 node | 5.230 | 0.456 | **11.5×** |
| 8 cores, 2 nodes × 4 | 10.411 | 0.911 | **11.4×** |
| Whole node (ASPIRE 128 cores vs Pi 4 cores) | 43.027 | 0.456 | **94×** |

## 2. Per core (GFLOP/s per core)

| Layout | ASPIRE 2A | Raspberry Pi 4 | ASPIRE ÷ Pi |
|---|---:|---:|---:|
| 1 core | 3.053 | 0.400 | 7.6× |
| 4 cores, 1 node | 1.308 | 0.114 | 11.5× |
| 8 cores, 2 nodes × 4 | 1.301 | 0.114 | 11.4× |
| Whole node | 0.336 | 0.114 | 2.9× |

## 3. How each machine scales

| Step | Raspberry Pi 4 | ASPIRE 2A |
|---|---:|---:|
| 1 → 4 cores on one node | 1.14× | 1.71× |
| 1 → 2 nodes (4 cores each) | 2.00× | 1.99× |

## 4. Memory traffic (HPCG's own estimate, GB/s)

| Layout | Raspberry Pi 4 | ASPIRE 2A | ASPIRE ÷ Pi |
|---|---:|---:|---:|
| 1 core | 3.06 | 23.6 | 7.7× |
| 4 cores, 1 node | 3.48 | 40.0 | 11.5× |
| 8 cores, 2 nodes × 4 | 6.94 | 79.7 | 11.5× |
| Whole node | 3.48 | 327.7 | 94× |

## 5. Run conditions

| Item | Raspberry Pi 4 | ASPIRE 2A |
|---|---|---|
| Valid results | 3 of 3 | 4 of 4 |
| Timed run (s) | 1813–1844 | 1805–1814 |
| Memory used (GB) | 0.80 / 3.22 / 6.44 | 0.8 / 3.2 / 6.4 / 103 |
| Temperature | 32–55 °C, never throttled | 50–59 °C |
| CPU clock | 1.8 GHz stock, steady during runs | not recorded |
| MPI | Open MPI 5.0.7 | Cray MPICH 8.1.15 |
| Network between nodes | Gigabit Ethernet (TCP) | Slingshot |
| Runs per layout | 1 | 1 |

Note: one run per layout on each machine, so run-to-run spread is not measured (the STREAM comparison used the mean of 3).
