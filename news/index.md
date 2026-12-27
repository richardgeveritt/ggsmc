# Changelog

## ggsmc 0.3.0

- New function
  [`summarise_output()`](https://richardgeveritt.github.io/ggsmc/reference/summarise_output.md):
  for each target, parameter and dimension, the weighted mean, standard
  deviation and quantiles of the points, and the effective sample size
  of their weights, as a data frame. (For MCMC output,
  `summarise_mcmc()` in the ggilike package.)
- New function
  [`plot_ess()`](https://richardgeveritt.github.io/ggsmc/reference/plot_ess.md)
  plots the effective sample size of the weights against the target
  (optionally relative to the number of points), with one line per
  external target when there are several.
- [`plot_time_series()`](https://richardgeveritt.github.io/ggsmc/reference/plot_time_series.md)
  gains an `intervals` argument, e.g. `intervals = c(0.05, 0.95)`:
  instead of one line per point, it plots the weighted mean at each
  index with a band between the weighted quantiles, for one target (the
  last, if `target` is not given). This stays readable with many
  particles. Without `intervals` (the default) the plot is unchanged:
  one line per point.
- New function
  [`plot_filter()`](https://richardgeveritt.github.io/ggsmc/reference/plot_filter.md)
  plots, for each parameter and dimension in its own panel, the weighted
  mean at each target with a band between two weighted quantiles: for
  the output of a particle filter or an ensemble Kalman filter, whose
  targets are the time steps, the filtering distribution over time.
- All four treat output with no `LogWeight` column, such as the output
  of an ensemble Kalman method, as equally weighted.
- Added tests (testthat).
- The animations in the vignette are shown again on the package website:
  `gifski` is now in Suggests, so the website’s build has a renderer for
  `gganimate` (without one, `gganimate` returns nothing when knitting).
  They are run only when pkgdown builds the site; elsewhere, such as in
  the vignette installed from CRAN, only their code is shown.
- New function
  [`plot_contour()`](https://richardgeveritt.github.io/ggsmc/reference/plot_contour.md)
  for contour plots of the (weighted) joint density of two parameters,
  estimated with a two-dimensional Gaussian kernel density estimate.
  Supports filled contours, a user-specified bandwidth and optional
  overlaid points.
- New function
  [`animate_contour()`](https://richardgeveritt.github.io/ggsmc/reference/animate_contour.md)
  animates the contour plot over targets (or external targets). The
  density is estimated separately for each frame on a common grid, and
  scaled by its maximum so that every frame shows the full set of
  contour levels.
- [`plot_time_series()`](https://richardgeveritt.github.io/ggsmc/reference/plot_time_series.md),
  [`animate_time_series()`](https://richardgeveritt.github.io/ggsmc/reference/animate_time_series.md)
  and
  [`animate_reveal_time_series()`](https://richardgeveritt.github.io/ggsmc/reference/animate_reveal_time_series.md)
  gain an `indices` argument to plot only chosen indices (values of the
  `Dimension` column).
- All exported functions now stop with an informative error when a
  required argument (e.g. `parameter`) is not supplied, and plotting
  functions stop with an error listing the available parameters (and
  dimensions) when a requested parameter is not in the output.
- [`animate_scatter()`](https://richardgeveritt.github.io/ggsmc/reference/animate_scatter.md)
  now defaults `x_dimension` and `y_dimension` to 1, matching
  [`plot_scatter()`](https://richardgeveritt.github.io/ggsmc/reference/plot_scatter.md).

## ggsmc 0.2.0

CRAN release: 2025-11-13

## ggsmc 0.1.2.2

Added argument `mcmc` for all functions to allow for plotting of output
from MCMC.
