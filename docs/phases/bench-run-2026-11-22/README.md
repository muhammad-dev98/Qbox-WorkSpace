# Bench run edbb5d63 (2026-11-22)

Full evidence export of the passed Smart Locker V1.0 bench test, taken from production before the board's identity was reset.

- Plan: "Smart Locker V1.0 Bench Test (no lock)" v2, 40 steps, no lock test (the supply is not rated for it yet).
- Device: QBOX-5CBDB713EEFA46509609 (serial 100000008B3ACF87). The board was reflashed on 2026-11-23 after its stick's filesystem was damaged,
  and generated a new identity, so the backend record for this identity was removed.
- Result: run PASSED, 40 of 40 steps; 59-minute burn-in, 90 samples, no errors; Final QA passed on attempt 5 (attempts 1-4 are kept in the file:
  2 timed out / failed because the Final QA lock check reset the board, 2 failed on camera memory).
- Operator confirmations (power rails, fan, buzzer) are in the results and the audit events, under the operator's login.

Files: `bench-run-edbb5d63-export.json` (+ `.sha256`).
