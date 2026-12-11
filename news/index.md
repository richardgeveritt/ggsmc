# Changelog

## ggsmc (development version)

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
