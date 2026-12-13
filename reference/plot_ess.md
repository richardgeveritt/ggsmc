# Plot the effective sample size of the weights at each target from algorithm output.

The effective sample size of the normalised weights \\w_i\\ of the
points at a target is \\1/\sum_i w_i^2\\: the number of equally weighted
points that would give an estimate of the same variance, roughly. It is
N for N equal weights and 1 when one point has all the weight. In SMC, a
fall in the effective sample size shows where successive targets are far
apart (and where the algorithm resampled, if it resamples when the
effective sample size falls below a threshold). Output with no LogWeight
column (such as the output of an ensemble Kalman method, whose members
are equally weighted) gives the number of points at each target.

## Usage

``` r
plot_ess(
  output,
  external_target = NULL,
  relative = FALSE,
  use_weights = TRUE,
  xlimits = NULL,
  ylimits = NULL,
  default_title = FALSE
)
```

## Arguments

- output:

  Output from the SMC, importance sampling or EnK algorithm, in tidy
  format.

- external_target:

  (optional) The external target to plot. (default is to use all
  external targets, each in its own colour, or to ignore if the column
  is not present)

- relative:

  (optional) If TRUE, plots the effective sample size divided by the
  number of points. (default is FALSE)

- use_weights:

  (optional) If FALSE, will ignore particle weights, giving the number
  of points at each target. (defaults to TRUE)

- xlimits:

  (optional) Input of the form c(start,end), which specifies the ends of
  the x-axis.

- ylimits:

  (optional) Input of the form c(start,end), which specifies the ends of
  the y-axis.

- default_title:

  (optional) If TRUE, will provide a default title for the figure. If
  FALSE, no title is used. (defaults to FALSE)

## Value

A line graph of the effective sample size against the target, in a
ggplot figure.
