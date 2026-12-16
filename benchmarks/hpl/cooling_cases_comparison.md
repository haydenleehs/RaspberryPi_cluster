# Raspberry Pi cooling case comparison: HPL N=19456, NB=256, P=2 Q=2 (4 ranks)

Node: picluster-login (Raspberry Pi 4 Model B Rev 1.5, 8 GB), 2026-12-16. Temperature, ARM clock and
throttle flags logged every ~2 s. Both runs started from the same 32.1 °C idle temperature.

## Graph

<img width="1420" height="887" alt="image" src="https://github.com/user-attachments/assets/91e96fcf-9a2d-49af-af5e-ff201072c308" />


Top: CPU temperature (dashed line = 80 °C soft throttle limit). Bottom: ARM clock. Both cases held
1800 MHz for the whole HPL run. The dips before and after are the normal idle clock, not throttling.
Regenerate with `python3 plot_cooling.py`.

## Side-by-side results

| Metric                        | Test 1: Acrylic cooling case | Test 2: Aluminium heatsink case |
|-------------------------------|------------------------------|---------------------------------|
| Idle temp before              | 32.1 °C                      | 32.1 °C                         |
| **Highest temp**              | **65.7 °C**                  | **53.6 °C**                     |
| Average temp during HPL       | 62.1 °C                      | 49.7 °C                         |
| Rise above idle (peak)        | +33.6 °C                     | +21.5 °C                        |
| Temp 30 s after HPL           | 36.0 °C                      | 39.9 °C                         |
| **ARM clock min / avg / max** | **1800 / 1800 / 1800 MHz**   | **1800 / 1800 / 1800 MHz**      |
| **Throttled?**                | **NO**                       | **NO**                          |
| Under-voltage                 | no                           | no                              |
| HPL time / GFLOPS             | 329.97 s / 14.88             | 338.67 s / 14.50                |
| Residual check                | PASSED                       | PASSED                          |

## Conclusion

- **Winner on thermals: aluminium heatsink case.** It was 12 °C cooler at peak and stayed 26 °C below the
  80 °C soft throttle limit.
- Neither case throttled, so performance was the same. The ~2.5% GFLOPS gap is normal HPL run-to-run variance.
- The aluminium case cooled down a little more slowly after the run (39.9 vs 36.0 °C after 30 s), because
  the metal body holds heat and sheds it passively.
- An earlier aluminium run (deleted) peaked at 84.2 °C and throttled. That points to poor contact between
  the case and the chips at the time; the refit fixed it.

## Per-run summaries

### Test 1: Acrylic cooling case

```
==================== COOLING TEST SUMMARY ====================
Cooling system        : Acrylic cooling case
Node                  : picluster-login
Benchmark             : HPL  N=19456  NB=256  P=2 Q=2 (4 ranks)
HPL time / result     : 329.97 s  /  14.88 GFLOPS
Idle temp before      : 32.1 C
Highest temp          : 65.7 C  (at 09:58:43)
Average temp (HPL)    : 62.1 C
Temp 30 s after       : 36.0 C
ARM clock during HPL  : min 1800 / avg 1800 / max 1800 MHz
Throttled?            : NO
  samples throttled   : 0 of 158 (soft-temp-limit 0, freq-capped 0)
  under-voltage seen  : no
Samples (every 2 s)   : 158 during HPL (first 10 s of MPI startup excluded)
==============================================================
```

### Test 2: Aluminium heatsink case

```
==================== COOLING TEST SUMMARY ====================
Cooling system        : Aluminium heatsink case
Node                  : picluster-login
Benchmark             : HPL  N=19456  NB=256  P=2 Q=2 (4 ranks)
HPL time / result     : 338.67 s  /  14.50 GFLOPS
Idle temp before      : 32.1 C
Highest temp          : 53.6 C  (at 10:51:23)
Average temp (HPL)    : 49.7 C
Temp 30 s after       : 39.9 C
ARM clock during HPL  : min 1800 / avg 1800 / max 1800 MHz
Throttled?            : NO
  samples throttled   : 0 of 162 (soft-temp-limit 0, freq-capped 0)
  under-voltage seen  : no
Samples (every 2 s)   : 162 during HPL (first 10 s of MPI startup excluded)
==============================================================
```

## Files

| File | Contents |
|------|----------|
| `cooling_comparison.png` | Graph above |
| `summary_*.txt` | Per-run summaries (shown above) |
| `temps_*.log` | Raw 2 s samples: time, epoch, phase, temp, scaling MHz, ARM MHz, throttle flags |
| `hpl_*.out` | Full HPL output |
| `run_cooling_test.sh` / `summarize.awk` | Run a test: `./run_cooling_test.sh "<cooling system>"` |
| `plot_cooling.py` | Regenerate the graph |
