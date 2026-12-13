# Plot the weighted mean and quantiles of each variable against the target, as for the output of a filter.

In the output of a particle filter or an ensemble Kalman filter, each
target is a time step, so this plots the filtering distribution over
time: for each parameter and dimension (each in its own panel), the
weighted mean of the points at each target, with a band between two
weighted quantiles. It can be used in the same way for any output with
several targets, such as the sequence of targets of an SMC sampler. The
means and quantiles are those of summarise_output. Output with no
LogWeight column (such as the output of an ensemble Kalman method) is
treated as equally weighted.

## Usage

``` r
plot_filter(
  output,
  parameters,
  dimensions = NULL,
  intervals = c(0.05, 0.95),
  external_target = NULL,
  use_weights = TRUE,
  xlimits = NULL,
  ylimits = NULL,
  default_title = FALSE
)
```

## Arguments

- output:

  Output from the SMC (including particle filter) or EnK algorithm, in
  tidy format.

- parameters:

  The parameters to plot.

- dimensions:

  (optional) A vector of the dimensions to plot, e.g. 1:2. (default is
  to plot all dimensions of each parameter)

- intervals:

  (optional) A vector c(lower,upper) of two probabilities, giving the
  quantiles at the ends of the band, or NULL for no band. (default is
  c(0.05,0.95))

- external_target:

  (optional) The external target to plot. (default is to use all
  external targets, each in its own colour, or to ignore if the column
  is not present)

- use_weights:

  (optional) If FALSE, will ignore particle weights. If TRUE, will use
  the particle weights. (defaults to TRUE)

- xlimits:

  (optional) Input of the form c(start,end), which specifies the ends of
  the x-axis.

- ylimits:

  (optional) Input of the form c(start,end), which specifies the ends of
  the y-axis (of every panel).

- default_title:

  (optional) If TRUE, will provide a default title for the figure. If
  FALSE, no title is used. (defaults to FALSE)

## Value

A ggplot figure with one panel per parameter and dimension.
