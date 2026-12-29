# Scientific methodology

## What Balance claims today
One thing: where your latest value lies relative to your own recent values. That is descriptive statistics. It implies
nothing about health or stress. Recovery is a second, experimental comparison, described below. `StressEngine` always returns `unavailable(methodNotValidated)`, and a test
enforces it for every scenario.

## Current rules (`quantile-baseline@1`, `usual-range-comparison@1`)

| Rule | Value | Basis | Evidence still needed |
| --- | --- | --- | --- |
| Baseline window | 28 days before the assessed day | Whole weeks balance weekday effects; within the 14 to 30 days in the brief | Stability against window length on real data |
| Minimum data | 14 days with data | Lower end of the brief | Error of the range at 14 compared with 28 days |
| Usual range | 10th to 90th percentile | Distribution-free, barely moved by outliers, explainable in a sentence | Whether 1 in 5 days outside is useful or noisy |
| Overnight HRV | Median SDNN within the main sleep period | Compares like with like: posture, activity, time of day | Readings per night on real watches |
| Current reading | At most 24 hours old | Product choice | Usability testing |
| Shortest night | 3 hours asleep. Less counts as a nap | Engineering choice. Someone who sleeps very little sees no night | Comparison with sleep diaries |
| Source | One per metric: the source used in the last 48 hours of data with the most days. All Apple devices count as one | Engineering choice. Devices measure differently | Overlapping recordings from two devices |
| Sleep gap | Up to 2 hours awake stays one night | Engineering choice | Comparison with sleep diaries |
| Plausibility limits | Heart rate 20 to 300 and so on | Catch corrupt data only | Rejection rate on real data |

**Expected false alarms.** By construction about 20% of ordinary days fall outside the range for each metric. With four
metrics, at least one will often be outside even when nothing has changed. The interface therefore says "below usual"
without alarm, and **these comparisons must not trigger notifications**.

"Coverage" (such as 22 of 28 days) is a count, never a probability.

## Recovery trend (`recovery-trend@1`, experimental)

For overnight SDNN and resting heart rate separately:

1. Take the natural logarithm of each day's value.
2. Average the last 7 days. At least 4 days are needed, one of them from today or yesterday.
3. Take the mean and standard deviation of the 28 days before those 7. At least 14 days are needed.
4. The usual band is that mean plus or minus 0.5 standard deviations, and never narrower than about 2 percent each way.
5. Leave out the most extreme of the last 7 days and average again. A sign counts only if it still lies outside the band,
   so one odd night never makes a trend.
6. A sign suggests strain when HRV is below its band, or resting heart rate is above its band.
7. No sign: "Usual". One: "Mixed signs". Both: "Below usual".

| Choice | Source | How well it is supported |
| --- | --- | --- |
| 7-day average against a fixed 3 to 4 week baseline | Manresa-Rocamora 2021 (review: 3 of 8 trials used it), Nuuttila 2024 | Used in practice. No method was shown to be best |
| Band of 0.5 standard deviations | Nuuttila 2024 describes it as common practice | Convention |
| Night-time values | Nuuttila 2024: night values reacted to heavy training in 24 runners | Small study, RMSSD from another device |
| Reading heart rate and HRV together | Altini and Plews 2021: both move with alcohol and illness, 9 million measurements | Direction supported. HRV was "sensitive but not specific" |
| Logarithm of SDNN | Studies use the logarithm of RMSSD | **Our transfer. Untested** |
| 4 of 7 days, 14 of 28 days, 2 percent floor, leaving one day out, the one-or-both rule | None | **Our choices. Untested** |

**Known weaknesses.** Apple Watch HRV missed the reference by 29 percent on average in 39 adults (O'Grady 2024), measured
awake with the Breathe app. Averaging removes random error but not bias that changes over time. The reviewed benefit
of HRV-guided training is small, and concerns athletes, not wellness.

**Expected errors**, from a simulation with invented noise, not from people. With independent days, about 7 percent of
ordinary weeks show "Mixed signs" and almost none "Below usual". If neighbouring days resemble each other and the two
measurements move together, this grows to about 12 to 17 percent and 2 to 4 percent. A lasting drop of 10 percent in HRV
with 6 percent more heart rate was shown as "Below usual" in about 63 percent of weeks. Real rates are unknown.
Therefore **no notification may use this result**.

**Before removing "Experimental":** measure real error rates, compare SDNN with RMSSD computed from heartbeat series, and
compare the result with people's own rating of their recovery.

## Why stress stays off

- Martinez 2022: in 657 office workers with fitness trackers, HRV explained about 1 percent of the variation in reported
  daily stress, and 2.2 percent in the best time window.
- Velmovitsky 2023: in 36 people, HRV from the Apple Watch ECG had only very weak correlations with stress questionnaires.
- Hernando 2018 and the review by Kim 2018 do find HRV changes during stress, mostly in controlled settings.

## Required before any stress score

1. **Literature review**, recorded with search terms, inclusion rules and an evidence table. Questions:
   - How strongly do SDNN and resting heart rate track stressors in daily life, as opposed to the laboratory?
   - How accurate is Apple Watch SDNN against ECG, by posture, motion, age and skin tone?
   - What does SDNN from a short recording support, given that it depends on recording length?
   - What is the smallest within-person change distinguishable from normal variation?
2. **Confounders** to measure or declare: exercise, alcohol, caffeine, illness, menstrual cycle, medication such as beta
   blockers, age, breathing rate, posture, time of day, sleep loss, heat, arrhythmia.
3. **Written protocol before looking at results**: target, reference, metrics, sample size, stopping rule.
4. **Reference comparison** against ECG: bias and limits of agreement, not only correlation.
5. **Perceived stress comparison** using a validated questionnaire and repeated momentary ratings, analysed within person.
6. **Independent data**: tune on one dataset and test on another with different people. No person in both.
7. **Error reporting**: false positives and negatives per person-week, by subgroup, with intervals.
8. **Baselines to beat**: "always usual" and "resting heart rate alone". A score that does not beat them is not shipped.
9. **Ethics and privacy approval** for any study with people, and **regulatory review** of the wording.

**Gate.** A score ships only if a pre-registered criterion is met on independent data and its error rates are
published in the app. Otherwise it stays off. Energy follows the same gate. Recovery is shown only as an experimental
comparison without a score.

## Sources

Found through Europe PMC on 28 December 2026. This was a targeted search, not a systematic review. "Full text" means that
the relevant passages were searched in the full text, not that the whole paper was appraised.

| Source | PMID | Read |
| --- | --- | --- |
| Manresa-Rocamora et al. 2021, HRV-guided training, systematic review. *Int J Environ Res Public Health* | 34639599 | Full text |
| Nuuttila et al. 2024, Morning versus nocturnal HR and HRV. *Sports Med Open* | 39503915 | Full text |
| Altini and Plews 2021, What is behind changes in resting HR and HRV? *Sensors* | 34883936 | Full text |
| Buchheit 2014, Monitoring training status with HR measures. *Front Physiol* | 24578692 | Full text |
| Martinez et al. 2022, HRV from fitness trackers and perceived stress. *JMIR Hum Factors* | 35925662 | Full text |
| O'Grady et al. 2024, Validity of Apple Watch Series 9 and Ultra 2. *Sensors* | 39409260 | Full text |
| Plews et al. 2013, Training adaptation and HRV in elite endurance athletes. *Sports Med* | 23852425 | Abstract |
| Velmovitsky et al. 2023, Can Apple Watch ECG quantify stress? *Front Public Health* | 37475772 | Abstract |
| Hernando et al. 2018, Validation of the Apple Watch for HRV. *Sensors* | 30103376 | Abstract |
| Kim et al. 2018, Stress and HRV. *Psychiatry Investig* | 29486547 | Abstract |
| Quer et al. 2020, Variability in daily resting heart rate. *PLoS One* | 32023264 | Abstract |

Simulated data in this repository tests software only. It is never evidence for a method.
