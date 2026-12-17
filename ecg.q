/ ============================================================================
/ ecg.q — a tick store for paper ECGs
/   q ecg.q            (expects ecg_samples.csv beside it)
/ ============================================================================

/ ─────────────────────────────── globals ───────────────────────────────────
.ecg.fs:        200f;          / sample rate of the stored series, Hz
.ecg.fsNative:  199.38;        / samples/s the paper actually resolves
.ecg.paperSpeed:25f;           / mm per second, printed on the strip
.ecg.gain:      10f;           / mm per mV, printed on the strip
.ecg.panelDur:  2.5;           / seconds per lead panel on a 12-lead printout
.ecg.stripDur:  10f;           / seconds per row
.ecg.leads12:   `I`II`III`aVR`aVL`aVF`V1`V2`V3`V4`V5`V6;
.ecg.limb:      `I`II`III`aVR`aVL`aVF;
.ecg.chest:     `V1`V2`V3`V4`V5`V6;
.ecg.layout:    (`I`aVR`V1`V4;`II`aVL`V2`V5;`III`aVF`V3`V6);
.ecg.rWin:      0.33;          / refractory window for R-peak picking, s
.ecg.openEnd:   2999.12.31;    / sentinel for an open-ended reference range

/ ─────────────────────────────── schema ────────────────────────────────────
ecg:([] time:`timestamp$(); study:`symbol$(); lead:`symbol$();
        t:`float$(); mv:`real$(); interp:`boolean$());

study:([study:`symbol$()]
        ts:`timestamp$(); site:`symbol$(); dept:`symbol$();
        mmPerSec:`float$(); mmPerMv:`float$();
        pxPerMmX:`float$(); pxPerMmY:`float$(); rotDeg:`float$();
        fsNative:`float$(); source:`symbol$(); waveform:`boolean$(); note:());

/ machine-printed measurements — exact, straight off the printout
meas:([] study:`symbol$(); param:`symbol$(); val:`float$(); unit:`symbol$());

/ reference ranges that change over time (lab, assay or guideline changes)
refrange:([] param:`symbol$(); validFrom:`date$(); validTo:`date$();
             lo:`float$(); hi:`float$(); unit:`symbol$(); src:`symbol$());

/ ──────────────────────────── study metadata ───────────────────────────────
/ recording timestamps below are placeholders, not the real date and time
`study upsert (`ECG2025;2025.01.01D00:00:00.000000000;`lab2;`;
   25f;10f;7.975;8.033;0.10;199.38;`paper;1b;
   "pink grid, trace separable; 12 leads + lead II rhythm strip digitised");
`study upsert (`ECG2026;2026.01.01D00:00:00.000000000;`lab2;`Cardiology;
   25f;10f;8.131;8.334;-1.30;203.28;`paper;0b;
   "grid printed in the same black ink as the trace; not separable from this photo");

meas:meas upsert flip `study`param`val`unit!flip (
  (`ECG2025;`rate;    69f;`bpm); (`ECG2025;`pr;  134f;`ms);
  (`ECG2025;`qrsd;     94f;`ms); (`ECG2025;`qt;  415f;`ms);
  (`ECG2025;`qtc;     445f;`ms); (`ECG2025;`pAxis; 46f;`deg);
  (`ECG2025;`qrsAxis; -8f;`deg); (`ECG2025;`tAxis; 34f;`deg);
  (`ECG2026;`rate;     68f;`bpm); (`ECG2026;`pr; 151f;`ms);
  (`ECG2026;`qrsd;    109f;`ms); (`ECG2026;`qt;  401f;`ms);
  (`ECG2026;`qtc;     427f;`ms); (`ECG2026;`pAxis; 33f;`deg);
  (`ECG2026;`qrsAxis; -6f;`deg); (`ECG2026;`tAxis; 30f;`deg));

/ ──────────────────── reference ranges, versioned in time ──────────────────
/ lab1 = first hospital (2018), lab2 = second hospital (2020 onwards).
/ Every row is a range as printed on one of the reports, with the window it
/ was in force for. Flagging a value therefore means an as-of lookup, not a
/ constant.
refrange:refrange upsert flip `param`validFrom`validTo`lo`hi`unit`src!flip (
  (`alt;  2018.07.21;2020.11.12; 0n;  50f;`U_L;  `lab1);
  (`alt;  2020.11.13;.ecg.openEnd;0n; 41f;`U_L;  `lab2);
  (`ast;  2018.07.21;2020.11.12; 0n;  50f;`U_L;  `lab1);
  (`ast;  2020.11.13;.ecg.openEnd;0n; 40f;`U_L;  `lab2);
  (`alp;  2018.07.21;2020.11.12; 30f;120f;`U_L;  `lab1);
  (`alp;  2020.11.13;.ecg.openEnd;40f;125f;`U_L; `lab2);
  (`hb;   2018.07.21;2020.11.12; 13.5;17.5;`g_dL;`lab1);
  (`hb;   2020.11.13;.ecg.openEnd;13f; 17f;`g_dL;`lab2);
  (`creat;2018.07.21;2020.11.12; 0.67;1.17;`mg_dL;`lab1);
  (`creat;2020.11.13;.ecg.openEnd;0.5; 1.4;`mg_dL;`lab2);
  (`wbc;  2018.07.21;2020.11.12; 4f;  10f;`k_uL; `lab1);
  (`wbc;  2020.11.13;.ecg.openEnd;4f; 12f;`k_uL; `lab2);
  (`plt;  2018.07.21;2020.11.12; 150f;400f;`k_uL;`lab1);
  (`plt;  2020.11.13;.ecg.openEnd;150f;450f;`k_uL;`lab2);
  (`mch;  2018.07.21;2020.11.12; 27f; 32f;`pg;   `lab1);
  (`mch;  2020.11.13;.ecg.openEnd;26f; 34f;`pg;  `lab2);
  (`gluR; 2018.07.21;2020.11.12; 70f;140f;`mg_dL;`lab1);
  (`gluR; 2020.11.13;.ecg.openEnd;0n; 200f;`mg_dL;`lab2);
  / HDL: lab2 printed a band until 2021, then switched to a risk-threshold rule
  (`hdl;  2020.11.13;2025.08.08;  40f; 60f;`mg_dL;`lab2);
  (`hdl;  2025.08.09;.ecg.openEnd;40f;  0n;`mg_dL;`lab2);
  / ECG intervals — general adult values, not printed on the reports
  (`rate; 2018.07.21;.ecg.openEnd;60f;100f;`bpm;  `general);
  (`pr;   2018.07.21;.ecg.openEnd;120f;200f;`ms;  `general);
  (`qrsd; 2018.07.21;.ecg.openEnd;0n; 120f;`ms;   `general);
  (`qtc;  2018.07.21;.ecg.openEnd;0n; 450f;`ms;   `general));

/ ───────────────────────────── load the samples ────────────────────────────
.ecg.load:{[f;s]
  r:("SSFFI";enlist",") 0: hsym f;
  r:select lead, t, mv:`real$mv, interp:interp=1 from r;
  t0:exec first ts from study where study=s;
  `ecg upsert update study:s, time:t0+`timespan$1e9*t from r;
  `study`lead`t xasc `ecg;
  @[`ecg;`study;`g#];
  count r };

/ ──────────────────────────── as-of range lookup ───────────────────────────
/ the range in force for one param on one date
.ecg.rangeOn:{[p;d]
  select param, lo, hi, unit, src from refrange
    where param=p, validFrom<=d, validTo>=d };

/ join the range in force onto a table of (param; date; val)
.ecg.withRange:{[tb]
  tb:`param`date xasc 0!tb;
  rr:`param`date xasc select param, date:validFrom, lo, hi, rsrc:src from refrange;
  aj[`param`date; tb; rr] };

.ecg.flag:{[v;lo;hi]
  $[(not null hi) & v>hi; `high;
    (not null lo) & v<lo; `low;
    `ok] };

/ every printed measurement against the range in force on its own study date
.ecg.auditMeas:{
  m:update date:(exec study!`date$ts from study)[study] from meas;
  m:.ecg.withRange select param, date, val, unit, study from m;
  update flag:.ecg.flag'[val;lo;hi] from m };

/ step series for plotting a range that moves over time
.ecg.band:{[p] `validFrom xasc select validFrom, validTo, lo, hi, src
                 from refrange where param=p };

/ ───────────────────────────── signal helpers ──────────────────────────────
.ecg.series:{[s;l] `t xasc select t, mv, interp from ecg where study=s, lead=l };

.ecg.thin:{[i;gap]
  f:{[g;acc;x] $[(0=count acc) | g<=x-last acc; acc,x; acc]};
  f[gap]/[`long$(); i] };

.ecg.rpeaks:{[s;l]
  d:.ecg.series[s;l]; v:"f"$d`mv;
  g:.ecg.fs*deltas v; e:8 mavg g*g;          / ~40 ms energy envelope
  i:where (e>0.25*max e) & (e>prev e) & (e>=next e);
  (d`t) .ecg.thin[i; `long$.ecg.rWin*.ecg.fs] };

.ecg.rr:{[s;l] 1_deltas .ecg.rpeaks[s;l] };
.ecg.hr:{[s;l] 60%avg r where (r>0.3)&(r:.ecg.rr[s;l])<2.0 };

/ beat matrix: one row per beat, pre/post seconds around each R peak
.ecg.beats:{[s;l;pre;post]
  d:.ecg.series[s;l]; v:"f"$d`mv; n:count v;
  a:`long$.ecg.fs*pre; b:`long$.ecg.fs*post;
  r:`long$.ecg.fs*.ecg.rpeaks[s;l]-first d`t;
  r:r where (r>=a) & r<n-b;
  {[v;a;b;i] v (i-a)+til a+b}[v;a;b] each r };

/ ─────────────────────────────── go ────────────────────────────────────────
.ecg.n:.ecg.load[`:ecg_samples.csv; `ECG2025];
-1"ecg.q loaded: ",string[.ecg.n]," samples, ",
   string[count distinct exec lead from ecg]," leads, ",
   string[count study]," studies";
