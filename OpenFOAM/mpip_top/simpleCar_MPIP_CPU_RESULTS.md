# simpleCar: MPI time and CPU use, 3n3c vs 3n12c

**3 cores beat 12 again: 307 s against 358 s.** With 12 cores the CPUs look about 97% busy, but 45%
of the run time is spent in MPI, the library the solver's processes use to exchange data.

## Setup

- Case: OpenFOAM v2512 `simpleCar`, largest mesh (`mesh_6x`, 465,840 cells), `simpleFoam`, 200 iterations
- Layouts: `3n3c` is 3 nodes with 1 rank each, `3n12c` is 3 nodes with 4 ranks each. A rank is one
  solver process, and each ran on its own core.
- Cluster: `picluster-node01` to `03`, Open MPI 5.0.7
- Date: 30 December 2026, Slurm jobs 555 (`3n3c`) and 556 (`3n12c`), run one at a time
- MPI time: measured with LLNL mpiP 3.5.0, options `-k 5 -f mpip_reports`
- CPU use: `top -b -1 -i -w 200 -d 5` on every node, one sample every 5 seconds

## Total time

| | 3n3c | 3n12c |
|---|---:|---:|
| ClockTime with mpiP and top | **307 s** | **358 s** |
| ClockTime without them (21 December) | 292 s | 310 s |
| Change | +5.1% | +15.5% |

## MPI time

AppTime is each rank's total run time. MPITime is the part of it spent inside MPI calls. The `*` row
adds up all ranks, so compare MPI% between layouts, not the `*` times.

### 3n3c

| Rank | Node | AppTime (s) | MPITime (s) | MPI% |
|---:|---|---:|---:|---:|
| 0 | node01 | 307 | 55.7 | 18.11 |
| 1 | node02 | 307 | 54.4 | 17.69 |
| 2 | node03 | 307 | 57.1 | 18.57 |
| **\*** | | **922** | **167** | **18.12** |

### 3n12c

| Rank | Node | AppTime (s) | MPITime (s) | MPI% |
|---:|---|---:|---:|---:|
| 0 | node01 | 358 | 143 | 40.00 |
| 1 | node01 | 358 | 158 | 44.20 |
| 2 | node01 | 358 | 160 | 44.64 |
| 3 | node01 | 358 | 169 | 47.09 |
| 4 | node02 | 358 | 154 | 43.07 |
| 5 | node02 | 358 | 166 | 46.42 |
| 6 | node02 | 358 | 165 | 45.96 |
| 7 | node02 | 358 | 181 | 50.67 |
| 8 | node03 | 358 | 158 | 44.09 |
| 9 | node03 | 358 | 161 | 44.84 |
| 10 | node03 | 358 | 161 | 44.83 |
| 11 | node03 | 358 | 167 | 46.72 |
| **\*** | | **4,300** | **1,940** | **45.21** |

### Totals over all ranks

| | 3n3c | 3n12c |
|---|---:|---:|
| MPI calls | 1.16 million | 10.96 million |
| Data sent | 0.50 GB | 2.4 GB |
| MPI time in the pressure solver (GAMG) | 50.4% | 49.9% |

### Top 5 MPI calls

Share of all MPI time. The number in brackets is the call's Site number in the mpiP report.

| MPI call and OpenFOAM function | 3n3c | 3n12c |
|---|---:|---:|
| Waitall, `GaussSeidelSmoother::smooth`: waiting for neighbours' edge values | 10.78% (9) | 8.51% (10) |
| Isend, `GaussSeidelSmoother::smooth`: sending edge values | 6.41% (286) | 3.99% (294) |
| Allreduce, `GAMGSolver::scale`: adding up a number across all ranks | 4.97% (75) | 5.87% (76) |
| Allreduce, `functionObjects::reference::calc`: post-processing check | 4.94% (236) | not in top 5 |
| Irecv, `GaussSeidelSmoother::smooth`: preparing to receive edge values | 4.01% (342) | 3.10% (351) |
| Allreduce, `PCG::scalarSolve`: coarsest level of the pressure solver | not in top 5 | 3.57% (191) |

## CPU use

Averages over the solver run: 61 samples per node for `3n3c`, 72 for `3n12c`. The first sample is left
out because it only covers the moment `top` started.

- **User:** running program code, mostly the solver
- **Kernel:** Linux working for the program, for example sending network data
- **Interrupts:** handling network traffic as it arrives
- **Busy:** everything except idle and waiting for disk

### Whole node, busy

| Node | 3n3c | 3n12c |
|---|---:|---:|
| node01 | 27.6% | 97.2% |
| node02 | 27.6% | 97.1% |
| node03 | 27.6% | 98.1% |

### 3n3c, per core

The solver ran on cpu0 of each node.

| Node | Core | User | Kernel | Interrupts | Idle | Busy |
|---|---|---:|---:|---:|---:|---:|
| node01 | **cpu0** | 87.1% | 10.2% | 1.5% | 0.8% | **98.8%** |
| | cpu1 | 2.0% | 1.5% | 0.0% | 96.2% | 3.5% |
| | cpu2 | 2.2% | 1.5% | 0.0% | 96.0% | 3.7% |
| | cpu3 | 2.6% | 1.7% | 0.0% | 95.1% | 4.3% |
| node02 | **cpu0** | 85.8% | 11.5% | 2.3% | 0.4% | **99.6%** |
| | cpu1 | 1.6% | 1.2% | 0.0% | 97.1% | 2.8% |
| | cpu2 | 2.6% | 1.7% | 0.0% | 95.1% | 4.3% |
| | cpu3 | 2.3% | 1.4% | 0.0% | 95.9% | 3.7% |
| node03 | **cpu0** | 87.2% | 10.9% | 1.5% | 0.4% | **99.6%** |
| | cpu1 | 2.1% | 1.3% | 0.0% | 96.3% | 3.4% |
| | cpu2 | 2.4% | 1.5% | 0.0% | 95.7% | 3.8% |
| | cpu3 | 2.2% | 1.4% | 0.0% | 96.0% | 3.6% |

### 3n12c, per core

| Node | Core | User | Kernel | Interrupts | Idle | Busy |
|---|---|---:|---:|---:|---:|---:|
| node01 | cpu0 | 70.3% | 19.8% | 7.2% | 2.2% | **97.3%** |
| | cpu1 | 74.5% | 22.7% | 0.0% | 2.8% | **97.1%** |
| | cpu2 | 74.8% | 22.3% | 0.0% | 2.9% | **97.1%** |
| | cpu3 | 74.1% | 23.0% | 0.0% | 3.0% | **97.0%** |
| node02 | cpu0 | 66.7% | 19.9% | 10.1% | 3.3% | **96.7%** |
| | cpu1 | 72.9% | 23.9% | 0.0% | 3.2% | **96.8%** |
| | cpu2 | 72.5% | 24.2% | 0.0% | 3.3% | **96.7%** |
| | cpu3 | 72.4% | 25.8% | 0.0% | 1.9% | **98.1%** |
| node03 | cpu0 | 70.7% | 21.3% | 6.2% | 1.8% | **98.2%** |
| | cpu1 | 75.9% | 22.2% | 0.0% | 1.9% | **98.1%** |
| | cpu2 | 75.7% | 22.5% | 0.0% | 1.9% | **98.1%** |
| | cpu3 | 74.8% | 23.4% | 0.0% | 1.9% | **98.1%** |

## What this means

- **A busy CPU is not always doing useful work.** Open MPI normally keeps checking for messages while
  it waits, and `top` counts that as busy. That is how `3n12c` can be about 97% busy with 45% of its
  time in MPI.
- **More ranks means more communication.** With the mesh cut into 12 pieces instead of 3, there were
  about 9.5 times as many MPI calls.
- **The computing got less efficient too.** Outside MPI, each rank spent about 252 s in `3n3c` and
  196 s in `3n12c`. Four times the cores would ideally bring that down to about 63 s. The likely
  cause is the shared path to memory, tested in [WHY_3_CORES_BEAT_12.md](WHY_3_CORES_BEAT_12.md).

**Recommendation:** use 3 nodes with 1 rank each for this case.

## Limits

- Each layout was run once with both tools. An earlier `3n3c` run with mpiP but no `top` (job 552)
  took 308 s with 18.18% MPI, so that result repeated well.
- mpiP probably causes most of the extra time, because it adds a small cost to every MPI call. That
  affects `3n12c` more. Use the 21 December times as the benchmark results, not these.
- MPI time includes waiting for other ranks, so it is not all network time.
- Both runs finished all 200 iterations, with solver residuals identical to the 21 December runs.
- No throttling: the highest temperature reading, taken before and after each run, was 40.4 °C.

## Files

The evidence is in this folder, one subfolder per layout ([3n3c](3n3c) and [3n12c](3n12c)), copied
unchanged from `/clusterfs/mpip_top/` on the cluster:

- `mpip_reports/`: the mpiP report, [3n3c](3n3c/mpip_reports/simpleFoam.3.3017.1.mpiP) and
  [3n12c](3n12c/mpip_reports/simpleFoam.12.4214.1.mpiP)
- `log.top.picluster-node01` to `node03`: the `top` logs
- `log.solver`: the solver output
- `run.sh`: the job file, with the mpiP and `top` lines
- `slurm-*.out` and `log.placement`: the SLURM output, and how many ranks ran on each node
- `system/`: the solver and mesh-splitting settings

To see the raw numbers, from this folder:

```bash
grep -A 17 "MPI Time (seconds)" */mpip_reports/*.mpiP
grep '%Cpu' 3n12c/log.top.picluster-node01
```
