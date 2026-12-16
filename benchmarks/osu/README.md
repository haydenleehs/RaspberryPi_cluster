# OSU Micro-Benchmarks Results — 2026-12-16

- **Suite:** OSU Micro-Benchmarks 7.5 (Open MPI, TCP over `eth0`, 1 GbE)
- **Nodes:** picluster-node01–03 (node04 drained: dead board, awaiting replacement)
- **Method:** jobs submitted one at a time with `sbatch --exclusive`, 1 rank per node
- **Raw output:** `osu-pt2pt-444.out`, `osu-coll-445.out`, `osu-pairs-446.out`

## Summary

| Test | Result |
|---|---|
| Latency, small messages (node01↔02) | ~32 µs |
| Bandwidth, 4 MB | 117.6 MB/s (about the 1 GbE maximum) |
| Bi-directional bandwidth, 4–32 KB | ~230 MB/s |
| Bi-directional bandwidth, ≥64 KB | ~117 MB/s (no full-duplex gain) |
| Barrier (3 nodes) | 112 µs |
| Allreduce, 4 B → 1 MB (3 nodes) | 115 µs → 32.5 ms |
| Alltoall, 1 B → 1 MB (3 nodes) | 76 µs → 22.8 ms |
| Pairwise bandwidth, 1 MB | 117.3 MB/s on every pair |

## Point-to-point (job 444, node01 ↔ node02)

| Size (B) | Latency (µs) | Bandwidth (MB/s) | Bi-dir bandwidth (MB/s) |
|---:|---:|---:|---:|
| 1 | 32.13 | 0.05 | 0.08 |
| 2 | 31.91 | 0.11 | 0.17 |
| 4 | 31.91 | 0.21 | 0.33 |
| 8 | 32.12 | 0.43 | 0.66 |
| 16 | 32.20 | 0.85 | 1.32 |
| 32 | 32.41 | 1.71 | 2.64 |
| 64 | 33.22 | 3.40 | 5.23 |
| 128 | 34.47 | 6.79 | 10.38 |
| 256 | 36.82 | 12.81 | 20.48 |
| 512 | 41.99 | 25.59 | 38.94 |
| 1024 | 51.76 | 50.43 | 76.86 |
| 2048 | 96.67 | 71.07 | 105.27 |
| 4096 | 103.02 | 109.46 | 211.21 |
| 8192 | 162.17 | 113.13 | 223.01 |
| 16384 | 231.94 | 115.14 | 229.17 |
| 32768 | 411.65 | 116.22 | 231.80 |
| 65536 | 771.39 | 112.00 | 116.49 |
| 131072 | 1364.67 | 114.74 | 117.07 |
| 262144 | 2528.85 | 116.19 | 137.48 |
| 524288 | 4791.81 | 116.83 | 120.22 |
| 1048576 | 9248.68 | 117.25 | 117.56 |
| 2097152 | 18155.88 | 117.48 | 117.53 |
| 4194304 | 35998.88 | 117.58 | 117.58 |

## Collectives (job 445, node01–03, 3 ranks)

**Barrier:** 111.94 µs average latency

| Size (B) | Allreduce (µs) | Alltoall (µs) |
|---:|---:|---:|
| 1 | — | 75.92 |
| 2 | — | 76.48 |
| 4 | 115.36 | 76.30 |
| 8 | 115.50 | 75.77 |
| 16 | 115.58 | 76.06 |
| 32 | 116.21 | 76.14 |
| 64 | 117.50 | 76.13 |
| 128 | 120.26 | 76.97 |
| 256 | 124.10 | 76.99 |
| 512 | 131.31 | 82.75 |
| 1024 | 154.54 | 93.49 |
| 2048 | 206.10 | 149.62 |
| 4096 | 279.10 | 169.56 |
| 8192 | 399.01 | 263.34 |
| 16384 | 561.92 | 428.28 |
| 32768 | 791.79 | 769.40 |
| 65536 | 1247.00 | 1805.60 |
| 131072 | 2232.82 | 2860.47 |
| 262144 | 9095.48 | 5398.71 |
| 524288 | 16922.32 | 11551.81 |
| 1048576 | 32486.62 | 22801.67 |

Allreduce uses MPI_INT, so its smallest message is 4 bytes.

## Pairwise bandwidth (job 446, 1 MB messages)

| Pair | Bandwidth (MB/s) |
|---|---:|
| node01 ↔ node02 | 117.29 |
| node01 ↔ node03 | 117.29 |
| node02 ↔ node03 | 117.28 |

## Notes

- **Bi-directional bandwidth:** at 64 KB and up it drops to about 117 MB/s, the same as one direction, so large messages don't get full-duplex speed. Possible causes are the TCP settings or the switch. Not investigated yet.
- **Running jobs at the same time skews results:** an earlier attempt today let the jobs share nodes (`sinfo` showed `mix`), and they competed for the network. Latency came out at 150–600 µs and barrier at 729 µs. Those results were discarded. Always submit these jobs one at a time with `--exclusive`.
- **node04 excluded:** `osu_pairs.sh` still lists node04, so the pairs test ran from a temporary copy that covers node01–03 only.
