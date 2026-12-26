# MATLAB stimulus-generation project

This project contains one entry script per protocol. Entry scripts are in
`Code/`; project-specific helper functions are in `Code/dependency/`.
Output WAVs, parameter MAT files, click ICI text files, and randomized playback
orders are written under `Stimuli/ID_ProtocolName/`. Protocols with multiple
modules use subfolders within the protocol folder. Protocols with multiple
modules use subfolders within the protocol folder.

## Runtime requirements

- MATLAB R2021a or newer is recommended.
- `Yulab-ZJU/MATLAB-Utils` must already be on the MATLAB path.
- Required MATLABUtils functions: `mu.ctgen`, `mu.tonegen`, `mu.tbgen`,
  and for PTS `mu.shortest_k_subseq`.
- `mu.tbgen` depends on `mu.tonegen`; `mu.tonegen` uses MATLABUtils helpers
  such as `mu.OptionState` and `mu.genRiseFallEdge`.
- `resample` is used by the TCI script if source WAV sample rates differ
  from the output sample rate (Signal Processing Toolbox).
- `mu.ctgen(...,'IRREG',...)` uses `normrnd`; the Effective Window module
  therefore requires Statistics and Machine Learning Toolbox.
- MATLABUtils functions are intentionally not copied into this project.

## Common output rules

Each stimulus condition is exported as one WAV file. `order.txt` contains one
row per playback trial and is randomized across conditions and repetitions.
`generation_parameters.mat` stores the generation parameters, stimulus
metadata, randomized order table, `sweeptimeMs`, `sweeploop`, and total time.

For click trains, each WAV has a matching `ICIseq_<StimulusID>.txt`.
For stereo click-train conditions, left and right channel sequences are
written separately as `_L.txt` and `_R.txt`. Tone-burst timing sequences are
stored in the MAT file, but are not written as click ICI text files.

The common exporter reports:

```text
sweeptime(ms) * sweeploop = total_duration_ms
```

`sweeptimeMs` is the exact average trial-cycle duration (stimulus duration plus
the configured rest interval); `sweeploop` is the total number of trials.
For variable-duration conditions, individual trial durations remain in
`order.txt` and the MAT file.

## Protocol scripts

| Script | Protocol |
|---|---|
| `Protocol_01_LocalVsGlobalTemporal.m` | Protocol 1: Local vs Global, temporal and frequency modules |
| `Protocol_02_EmergingTemporal.m` | Protocol 2: Emerging, temporal |
| `Protocol_03_EmergingFrequency.m` | Protocol 3: Emerging, frequency |
| `Protocol_04_PTS.m` | Protocol 4: Preferred Temporal Structure (PTS) |
| `Protocol_04_PTS_FrozenNoiseControl.m` | Optional PTS frozen-noise temporal-envelope control |
| `Protocol_05_TSNIW.m` | Protocol 5: TS-NIW temporal and spectral modules |
| `Protocol_06_TemporalVsSpatialGrouping.m` | Protocol 6: Temporal vs spatial grouping |
| `Protocol_07_TwoTypesOfPitch_TEMPLATE.m` | Protocol 7: parameter template only; source protocol is incomplete |
| `Protocol_08_TCI.m` | Protocol 8: Temporal Context Invariance |
| `Protocol_09_TransitionalClickTrain.m` | Protocol 9: Transitional click train |
| `Protocol_10_Offset.m` | Protocol 10: Offset |
| `Protocol_11_TemporalFrequencyTuning.m` | Protocol 11: Temporal/frequency tuning |
| `Protocol_12_H2_TemporalStructureLocalDetection.m` | Protocol 12: H2 local-detection experiment |

## Protocol 7 is intentionally a template

The current protocol source only gives the conceptual description
("temporal pitch: click train vs frequency pitch; tone-burst screening: ITI,
F2 change"). It does not specify numeric ICI/ITI values, trial durations,
F2 values, repeat number, or rest duration. The script therefore stops with
an explicit error until those parameters are entered. It does not invent them.

## Protocol 8: TCI source sounds

Place exactly 10 natural-sound WAV files (each at least 2 seconds long) in:

```text
Stimuli/TCI_SourceSounds/
```

The script uses the five segment durations in the local protocol
(31.25, 62.5, 125, 250, 500 ms), two orders per duration, 20-second
sequences, and three repeats. The 10-source/2-second structure follows
Norman-Haignere et al. (2022), “Multiscale temporal integration organizes
hierarchical computation in human auditory cortex,” *Nature Human Behaviour*
6, 455–469, DOI: 10.1038/s41562-021-01261-y. The paper identifies the
reference implementation at https://github.com/snormanhaignere/TCI and the
source-data repository at https://github.com/snormanhaignere/NHB-TCI-source-data.
Source audio files are not bundled.

The original TCI implementation uses 31.25-ms raised-cosine cross-fading.
The helper included here uses length-preserving raised-cosine edge ramps,
capped at half of each segment duration, so the exported sequence remains
20 seconds at every segment duration. This is an explicit implementation
choice and should be reviewed if exact replication of the original
cross-fade implementation is required.

## PTS

`Protocol_04_PTS.m` writes to `Stimuli/P04_PreferredTemporalStructure_PTS/`
and adapts the sequence-generation logic from
`TOMORI233/PTS/stiGen.m`:
- ICI alphabet: 2:20 ms
- order-3 De Bruijn carrier
- 60-interval randomized head and tail
- S1, S2, flip(S1), flip(S2)
- S2 selected from 1000 candidates using `calcSequenceDifference`

The project-specific PTS helper `calcSequenceDifference.m` is included in
`Code/dependency/`. `mu.shortest_k_subseq` remains an external MATLABUtils
function and is not copied. `generateFrozenNoiseICI.m` and the optional
`Protocol_04_PTS_FrozenNoiseControl.m` adapt the PTS frozen-noise control.
PTS neural-data analysis scripts and TDT parsing scripts are not included
because this package is for stimulus generation.

## Assumptions / items requiring confirmation

1. **Protocol 1–3 long insert sequences:** the scripts interpret the notation
   as an initial 2-s carrier segment followed by each listed insert block and
   a 2-s return-to-carrier segment. The source's reported total-duration
   estimates do not arithmetically reconcile with all listed insert counts
   and segment durations. The WAV duration is therefore calculated from the
   explicit generated ICI/tone-burst sequence rather than hard-coded.
2. **Protocol 6 stereo mapping:** `ipsiChannel = "left"` is an editable default.
   Change it to `"right"` if the physical channel mapping requires it. The
   WAV contains independent left/right signals; speaker azimuth (±45° or
   ±90° control) is a playback-system setting and is not encoded in the WAV.
3. **Protocol 10 noise control:** the source specifies a noise condition but
   not its level. `noiseRMS = 0.1` is an editable placeholder, not a
   source-specified level.
4. **Protocol 12 F2 selection:** the script balances six F2 levels, five repeats
   each, giving 30 trials per ICI. This is a reproducible implementation of
   random selection from the six-value pool. The source says F2 is randomly
   selected but does not specify whether selection is per trial or per event.
5. **Protocol 8 boundary smoothing:** the script uses a length-preserving
   raised-cosine edge-ramp implementation, not the original external
   `concat_with_crossfade` function. It preserves 20-s duration but is not
   bit-for-bit identical to the published stimulus generator.

## Running

Add `Code/` and `Code/dependency/` to the MATLAB path, ensure MATLABUtils is
available, then run the desired script. Each script derives the project root
from its own location, so it does not depend on the current working directory.
