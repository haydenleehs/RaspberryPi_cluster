# Raspberry Pi cooling case comparison: HPL N=19456, NB=256, P=2 Q=2 (4 ranks)

Node: picluster-login (Raspberry Pi 4 Model B Rev 1.5, 8 GB), 2026-12-16. Temperature, ARM clock and
throttle flags logged every ~2 s. Tests 1 and 2 started HPL from 32.1 °C. Test 3 started from 36.0 °C: with
no fans the Pi idles at about 35–37 °C and would not cool to 32.1 °C, so compare the **rise above start** as well
as the peak.

## Graph

<img width="1526" height="887" alt="image" src="https://github.com/user-attachments/assets/1a25c1ad-9a33-4403-8aff-181ef5785a07" />

Top: CPU temperature (dashed line = 80 °C soft throttle limit; dots mark each run's peak). Bottom: ARM clock.
All three setups held 1800 MHz for the whole HPL run. The dips before and after are the normal idle
clock, not throttling. Regenerate with `python3 plot_cooling.py`.

## Side-by-side results

| Metric                        | Test 1: Acrylic cooling case | Test 2: Aluminium heatsink case (with fans) | Test 3: Aluminium heatsink case (no fans) |
|-------------------------------|------------------------------|---------------------------------------------|-------------------------------------------|
| Temp at HPL start             | 32.1 °C                      | 32.1 °C                                     | 36.0 °C                                   |
| **Highest temp**              | **65.7 °C**                  | **53.6 °C**                                 | **62.3 °C**                               |
| Rise above start (peak)       | +33.6 °C                     | **+21.5 °C**                                | +26.3 °C                                  |
| Average temp during HPL       | 62.1 °C                      | 49.7 °C                                     | 55.5 °C                                   |
| Temp 30 s after HPL           | 36.0 °C                      | 39.9 °C                                     | 48.7 °C                                   |
| **ARM clock min / avg / max** | **1800 / 1800 / 1800 MHz**   | **1800 / 1800 / 1800 MHz**                  | **1800 / 1800 / 1800 MHz**                |
| **Throttled?**                | **NO**                       | **NO**                                      | **NO**                                    |
| Under-voltage                 | no                           | no                                          | no                                        |
| HPL time / GFLOPS             | 329.97 s / 14.88             | 338.67 s / 14.50                            | 337.99 s / 14.53                          |
| Residual check                | PASSED                       | PASSED                                      | PASSED                                    |

## Conclusion

- **Best: aluminium heatsink case with fans.** It had the lowest peak (53.6 °C) and the smallest rise
  (+21.5 °C), and levelled off at about 52 °C after about 3 minutes.
- **Aluminium case without fans comes second.** Its rise above start was +26.3 °C, against +33.6 °C for acrylic,
  and its peak (62.3 °C) stayed 17.7 °C below the 80 °C soft throttle limit, even starting 3.9 °C warmer.
  But it **never levelled off**: it was still around 60–61 °C and creeping up when HPL ended, so a longer
  workload would push it higher. It also idles warm (about 35–37 °C) and cooled down slowest afterwards
  (48.7 °C after 30 s), since the metal body sheds heat passively.
- **Acrylic cooling case:** it heated up fastest and ran hottest (65.7 °C), though it levelled off within
  about 1.5 minutes.
- **No setup throttled**, so performance was the same. The GFLOPS spread (14.50–14.88, about 2.5%) is
  normal HPL run-to-run variance.
- An earlier no-fan run (deleted) started from 29.7 °C after a cold boot and peaked at 58.4 °C.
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

### Test 2: Aluminium heatsink case (with fans)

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

### Test 3: Aluminium heatsink case (no fans)

```
==================== COOLING TEST SUMMARY ====================
Cooling system        : Aluminium heatsink case no fans
Node                  : picluster-login
Benchmark             : HPL  N=19456  NB=256  P=2 Q=2 (4 ranks)
HPL time / result     : 337.99 s  /  14.53 GFLOPS
Idle temp before      : 36.0 C
Highest temp          : 62.3 C  (at 15:02:28)
Average temp (HPL)    : 55.5 C
Temp 30 s after       : 48.7 C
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
| `run_cooling_test.sh` / `summarize.awk` | Run a test: `./run_cooling_test.sh "<cooling system>"` (add `START_TEMP=32.1` in front to start HPL at a set temperature) |
| `plot_cooling.py` | Regenerate the graph |
