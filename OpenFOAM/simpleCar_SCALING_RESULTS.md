# simpleCar scaling results

**Fastest layout on every mesh: 3 nodes with 1 core each (`3n3c`).** It reaches 2.69x the
single-core speed on the largest mesh. Using all 12 cores is slower than using 3.

![Speedup over 1 core for each layout and mesh](scaling_simple.png)

## Setup

- Case: OpenFOAM v2512 `simpleCar` tutorial (2D, `simpleFoam`, k-epsilon)
- Cluster: 3 nodes (`picluster-node01` to `03`), 4 cores used per node at most
- Date: 21 December 2026, Slurm jobs 449-466 (scaling) and 472-477 (core binding)
- Each run does exactly 200 iterations; all 24 runs finished with exit code 0
- Times are averages over iterations 50-190
- Layout names are `<nodes>n<total cores>c`, so `3n12c` is 3 nodes and 12 cores in total

## Time per iteration (seconds)

| Layout | mesh_1x (12,940 cells) | mesh_3x (116,460 cells) | mesh_6x (465,840 cells) |
|---|---:|---:|---:|
| 1n1c | 0.124 | 0.898 | 3.483 |
| 1n4c | 0.110 | 0.892 | 3.426 |
| 2n2c | 0.086 | 0.522 | 1.847 |
| **3n3c** | **0.079** | **0.374** | **1.294** |
| 2n8c | 0.115 | 0.549 | 1.886 |
| 3n12c | 0.131 | 0.452 | 1.397 |

## Speedup over 1 core (parallel efficiency)

Efficiency is speedup divided by the number of cores.

| Layout | mesh_1x | mesh_3x | mesh_6x |
|---|---:|---:|---:|
| 1n1c | 1.00 (100%) | 1.00 (100%) | 1.00 (100%) |
| 1n4c | 1.12 (28%) | 1.01 (25%) | 1.02 (25%) |
| 2n2c | 1.45 (72%) | 1.72 (86%) | 1.89 (94%) |
| **3n3c** | **1.56 (52%)** | **2.40 (80%)** | **2.69 (90%)** |
| 2n8c | 1.08 (13%) | 1.64 (20%) | 1.85 (23%) |
| 3n12c | 0.95 (8%) | 1.98 (17%) | 2.49 (21%) |

## Core binding test

Seconds per iteration, with OpenMPI's default binding (each rank on its own core) and with none:

| Mesh | Layout | Default binding | No binding |
|---|---|---:|---:|
| mesh_3x | 1n4c | 0.892 | 0.893 |
| mesh_3x | 3n12c | 0.452 | 0.452 |
| mesh_6x | 1n4c | 3.426 | 3.410 |
| mesh_6x | 3n12c | 1.397 | 1.405 |

Binding changes the time by less than 1%. Leaving one core free per node (`3n9c`, default
binding) gives 0.407 s on mesh_3x and 1.302 s on mesh_6x: faster than `3n12c`, but still
slower than `3n3c`.

## What this means

- **Adding nodes helps.** The larger the mesh, the closer the speedup is to ideal.
- **Adding cores within a node barely helps, or slows the run down.** This usually points to
  memory bandwidth as the limit, but these tests did not measure bandwidth directly.
- **Small meshes gain little.** On mesh_1x, all 12 cores are slower than one.

**Recommendation:** use 3 nodes with 1 rank each (`-N 3 --ntasks-per-node=1`) for this case at
these mesh sizes.

## Limits

- Each layout was run once, so small differences may be noise.
- These are timing runs: no flow fields were saved, and 200 iterations does not show convergence.

## Files

- `results.csv`: all scaling measurements
- `bindtest/results_bind.csv`: core binding measurements
- `scaling_simple.png`: the plot above, made by `plot_simple.py`
- `scaling.png`: detailed plot with time per iteration, speedup and efficiency
- `runs/<mesh>/<layout>/`: logs for each run
