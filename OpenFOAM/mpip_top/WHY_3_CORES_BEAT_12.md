# Why 3 cores beat 12 in simpleCar

**The 4 cores in each Pi share one slow path to memory.** One core already fills it, so the other
three mostly wait. Extra cores also add MPI time (messages, and waiting for other cores).

Think of 4 cooks sharing one small fridge door: more cooks don't make dinner faster, and they spend
more time talking to each other. That talking is MPI.

## Is MPI the problem?

Partly. It adds time, but it works properly. Memory is the main limit, except on the small mesh,
where MPI is.

## What to do

- Run simpleCar on **3 nodes with 1 core each**.
- To go faster, **add more Pis**, not more cores.

## Where the time goes

Seconds per iteration on 3 nodes, lower is better:

| Mesh | Cores | Computing | MPI | Total |
|---|---:|---:|---:|---:|
| Small (12,940 cells) | 3 | 0.041 | 0.044 | **0.085** |
| | 12 | 0.029 | 0.107 | **0.136** |
| Medium (116,460 cells) | 3 | 0.315 | 0.097 | **0.413** |
| | 12 | 0.230 | 0.256 | **0.486** |
| Large (465,840 cells) | 3 | 1.312 | 0.216 | **1.528** |
| | 12 | 1.031 | 0.482 | **1.512** |

12 cores compute a little faster, but MPI time more than doubles.

## How the time was measured

Total and MPI time were measured. **Computing = total - MPI.**

| Time | How | Script | Saved in |
|---|---|---|---|
| Total | Saves the clock time whenever the solver prints `Time = ` | `stamp.sh` | `log.iterclock` |
| MPI | Times every call to the common MPI functions | `prof.c` | `prof.<node>.<pid>` |
| Computing | Total - MPI, worked out after the job | `rep.py` | only printed |

Example, large mesh on 3 cores: 1.528 s total - 0.216 s MPI = 1.312 s computing.

**The MPI timer** is a small home-made profiler. `LD_PRELOAD` loads it in front of Open MPI, so
OpenFOAM isn't changed. For each MPI call it starts a timer, runs the real MPI function (through
PMPI, MPI's built-in profiling interface), then stops the timer and adds the time to a running total.

`solve.sbatch` loads the timer and runs the solver. `rep.py` then averages over all cores and
iterations, leaving out the first 5. To see the split for one run:

```bash
cd /clusterfs/mpi_diagnosis && python3 rep.py work/6x_3n3c_rerun
```

Keep in mind:

- MPI time includes waiting for slower cores, so it isn't all network time.
- Computing includes waiting for memory, writing files, and any MPI function not listed in `prof.c`.
- With and without the timer, total time matched within about 2% on the small and medium meshes.
  The large mesh varied more between runs.
- The timer hasn't been checked against an established MPI profiler.

## Proof that memory is the limit

| Test on one Pi | 1 core | 4 cores |
|---|---:|---:|
| Memory speed (STREAM-style triad), all cores together | 5.1 GB/s | 4.0 GB/s |
| Pure arithmetic, all cores together | 0.26 Gop/s | 1.0 Gop/s |
| Separate solver copies, no MPI communication, time per iteration | 0.95 s | about 3.2 s |

The cores are fine: arithmetic runs almost 4x faster on 4 cores. Memory doesn't speed up at all.

## What isn't the cause

- **Network:** 112 MB/s and 30 µs between Pis, normal for gigabit
- **Pinning:** less than 1% difference
- **Heat:** no throttling in any solver run

## How sure is this?

- **Small and medium meshes:** confident. 3 cores won in every run.
- **Large mesh:** about a tie. 3 cores were 7% faster in the original 200-iteration runs, but level
  with 12 in these shorter ones. Each layout was only run a few times.

## Test details

- Date: 28 December 2026, `picluster-node01` to `03`, OpenFOAM v2512, Open MPI 5.0
- Jobs: 501-503 (memory and network), 504-506 (separate copies), 507, 510, 511, 514, 518 and 532
  (the time table)
- Length: 80 iterations (small), 40 (medium) and 20 (large), leaving out the first 5
- These runs are shorter than the ones in
  [simpleCar_SCALING_RESULTS.md](../simpleCar/simpleCar_SCALING_RESULTS.md), so the times differ slightly
- Raw output: `/clusterfs/mpi_diagnosis/`
