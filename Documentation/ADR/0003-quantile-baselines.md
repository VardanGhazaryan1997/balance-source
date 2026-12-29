# 3. Describe the usual range with quantiles

**Status:** accepted for descriptive use, 28 December 2026.

**Context.** Baselines must be personal, tolerate outliers and gaps, and avoid invented weights.

**Decision.** Use the 10th to 90th percentile of daily values from the previous 28 days, once 14 have data. The assessed
day is excluded.

**Alternatives.** Mean and standard deviation: moved by outliers, and HRV is skewed. Median and MAD: robust, but symmetric
and harder to explain. Exponential weighting: adapts smoothly, but needs a decay rate we cannot justify yet.

**Consequences.** Easy to explain and reproduce. About one ordinary day in five falls outside for each metric, so the
result must not drive alerts. A slow drift becomes the new usual within a month, so long-term change needs its own view.
