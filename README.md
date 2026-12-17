# ecg-q

**[Read the write-up &rarr;](https://rohanshiloh.github.io/ecg-q/)**

A tick store for paper ECGs: a photographed 12-lead printout turned into a
sample-level time series and loaded into a kdb+ table called `ecg`.

The grid on the paper is the ruler. A Fourier estimate of its pitch fixes
millimetres per pixel, and the printed 25 mm/s and 10 mm/mV convert that to
seconds and millivolts. Twelve leads and a lead II rhythm strip come out at
200 Hz, 8,000 samples, every sample flagged as measured or interpolated.

## Files

| file | what it is |
|---|---|
| `ecg.q` | schema, globals, versioned reference ranges, signal helpers |
| `ecg_samples.csv` | the digitised samples: `lead,strip,t,mv,interp` |
| `index.html` | the write-up: method, calibration, validation, limits (served at the link above) |

## Run

    q ecg.q

## Accuracy

Calibration is grid-derived and cross-checked against numbers the ECG machine
printed from its own digital signal:

- heart rate within about 2% of the printed rate, the three rows of the sheet
  agreeing with each other to 0.6%
- R-wave progression V1 0.44 -> V4 1.38 -> V6 0.91 mV, peaking at V4
- aVR inverted, as it should be
- the 1 mV calibration pulse measures 0.90 mV, so treat absolute millivolts as
  carrying up to 10% error

Timestamps and site names in `ecg.q` are placeholders. A second printout is
present as metadata only, with `waveform:0b`: its grid is printed in the same
black ink as the trace and will not separate from a photograph.

rohanshiloh@outlook.com
