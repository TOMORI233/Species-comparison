# Project-specific dependencies

All files in this folder are project-specific and are not part of MATLABUtils.

| File | Purpose |
|---|---|
| `makeStimulusRecord.m` | Standardized stimulus record |
| `makeClickTrain.m` | Wrapper around `mu.ctgen` |
| `makeToneBurstTrain.m` | Wrapper around `mu.tbgen` |
| `makeComplexTone.m` | Wrapper around `mu.tonegen` |
| `makeStereoWave.m` | Ipsilateral/contralateral stereo mapping |
| `writeStimulusSet.m` | WAV, MAT, ICI sequence and order export |
| `generatePairBalancedICISequence.m` | Protocol 2 pair-sum-constrained ICIs |
| `generateDiscreteICISequence.m` | Protocol 5 discrete ICI sequences |
| `generateTCIOrders.m` | TCI order generation with different predecessors |
| `concatSegmentsWithRaisedCosine.m` | Length-preserving TCI boundary ramps |
| `buildTCIStimuli.m` | TCI source loading, segmentation and order generation |
| `calcSequenceDifference.m` | PTS S1/S2 difference score, adapted from PTS |
| `generateFrozenNoiseICI.m` | Frozen-noise temporal-pulse helper, adapted from PTS |

External MATLABUtils functions are intentionally not duplicated.
