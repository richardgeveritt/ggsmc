# Weighted summaries of each parameter from algorithm output.

For each target (and external target, if present), each parameter and
each of its dimensions, the weighted mean, standard deviation and
quantiles of the points, and the effective sample size of their weights.
Output with no LogWeight column (such as the output of an ensemble
Kalman method), or use_weights=FALSE, gives every point the same weight.
For the output of MCMC, see summarise_mcmc in the ggilike package.

## Usage

``` r
summarise_output(
  output,
  parameters = NULL,
  probs = c(0.025, 0.5, 0.975),
  target = NULL,
  external_target = NULL,
  use_weights = TRUE
)
```

## Arguments

- output:

  Output from the SMC, importance sampling or EnK algorithm, in tidy
  format.

- parameters:

  (optional) The parameters to summarise. (default is all parameters)

- probs:

  (optional) The probabilities of the quantiles to report. (default is
  c(0.025,0.5,0.975))

- target:

  (optional) The target to summarise. (default is all targets)

- external_target:

  (optional) The external target to summarise. (default is all external
  targets, or to ignore if the column is not present)

- use_weights:

  (optional) If FALSE, will ignore particle weights. If TRUE, will use
  the particle weights. (defaults to TRUE)

## Value

A data frame with one row per target (and external target), parameter
and dimension: the columns ExternalTarget (if present), Target (if
present), ParameterName and Dimension, then Mean, SD, a column per
quantile (named Q2.5, Q50, Q97.5, ...) and ESS.

## Details

The weights are normalised within each target. The standard deviation is
that of the weighted empirical distribution, \\\sqrt{\sum_i w_i (x_i -
\bar{x})^2}\\, with no correction for bias. The quantile for probability
p is the smallest value at which the total weight of the points at or
below it reaches p (with equal weights, the same as quantile(type=1)).
The effective sample size is \\1/\sum_i w_i^2\\ for normalised weights
\\w_i\\.
