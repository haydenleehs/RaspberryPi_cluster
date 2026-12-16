# OSU Micro-Benchmarks — Network Latency and Bandwidth

The [OSU Micro-Benchmarks](https://mvapich.cse.ohio-state.edu/benchmarks/)
(version 7.5) measure how fast MPI can send messages between processes. Here
they test the **gigabit Ethernet network** between the Pis: how long a tiny
message takes (*latency*), how much data per second a big message can carry
(*bandwidth*), and how fast group operations across all 4 nodes are
(*collectives*).

Every run places **one rank per node**, so all traffic goes over the network,
not through shared memory inside one Pi. The runs set
`OMPI_MCA_btl_tcp_if_include=eth0` to force MPI onto the cluster's wired LAN.

Only the results are kept here; the job scripts, raw output, compiled
benchmarks and OSU source code have been removed from this repo.

---

## Results

### Point-to-point: node01 ↔ node02

| Message size | Latency | Bandwidth |
|---|---|---|
| 1 B | **31.7 µs** | 0.05 MB/s |
| 1 KB | 51.3 µs | 50.6 MB/s |
| 4 KB | 102.7 µs | 110.1 MB/s |
| 64 KB | 765 µs | 112.0 MB/s |
| 1 MB | 9.2 ms | 117.3 MB/s |
| 4 MB | 36.0 ms | **117.6 MB/s** |

- **Latency is about 32 µs** for small messages. That's the minimum cost of
  any message between Pis.
- **Bandwidth peaks at 117.6 MB/s**, which is about 940 Mbit/s, essentially
  the full speed of gigabit Ethernet.
- Bandwidth reaches its maximum from about **4 KB** messages upwards.
  Smaller messages are dominated by latency.
- The two runs (jobs 22 and 28) agree within 1 %, so the results are stable.

**Bidirectional bandwidth** (both sides sending at once) reaches up to
about **232 MB/s** for 8–32 KB messages, which is both directions of gigabit running
at full speed. For messages of 64 KB and above it drops back to about
**117 MB/s**, the same as one direction. So large two-way transfers don't
get the full-duplex benefit on this setup.

### Every pair of nodes

1 MB bandwidth between every pair of nodes:

| | node02 | node03 | node04 |
|---|---|---|---|
| **node01** | 117.27 | 117.29 | 117.30 |
| **node02** | | 117.26 | 117.27 |
| **node03** | | | 117.28 |

All six links are the same, within 0.04 MB/s. There are no bad cables or slow
switch ports.

### Collectives: all 4 nodes

| Operation | Small message | 1 KB | 1 MB |
|---|---|---|---|
| Barrier (sync all ranks) | **98 µs** | | |
| Allreduce (sum across all ranks) | 83 µs | 109 µs | 18.3 ms |
| All-to-all (everyone sends to everyone) | 93 µs | 112 µs | 36.0 ms |

Any operation that synchronises the whole cluster costs at least about **0.1 ms**.
That's why the demos in `simulation/` avoid communicating inside their main
loops.
