# An animated contour plot of the joint density of two variables across targets.

For each frame of the animation (each target, or each external target),
the density is estimated using a (weighted) two-dimensional Gaussian
kernel density estimate, evaluated on a grid common to all frames. Each
frame's density is scaled by its maximum before the contours are drawn,
so the contour levels are relative to the peak of the density in that
frame: this shows the shape of the density in every frame, including
diffuse early targets.

## Usage

``` r
animate_contour(
  output,
  x_parameter,
  x_dimension = 1,
  y_parameter,
  y_dimension = 1,
  target = NULL,
  external_target = NULL,
  use_initial_points = TRUE,
  use_weights = TRUE,
  mcmc = FALSE,
  filled = FALSE,
  bins = 10,
  n_grid = 100,
  bandwidth = NULL,
  show_points = FALSE,
  max_size = 1,
  alpha = 0.1,
  xlimits = NULL,
  ylimits = NULL,
  default_title = FALSE,
  duration = NULL,
  animate_plot = TRUE,
  save_filename = NULL,
  save_path = NULL
)
```

## Arguments

- output:

  Output from the SMC or EnK algorithm.

- x_parameter:

  The parameter indexed by the x-axis.

- x_dimension:

  (optional) The dimension of the x-parameter. (default is 1)

- y_parameter:

  The parameter indexed by the y-axis.

- y_dimension:

  (optional) The dimension of the y-parameter. (default is 1)

- target:

  (optional) If specified, will fix to this target, and animate over
  ExternalTarget (if present in output).

- external_target:

  (optional) If specified, will fix to this external_target, and animate
  over Target.

- use_initial_points:

  (optional) If target is not specified and this argument is TRUE, will
  add the initial unweighted proposed points to the output to be
  plotted. (default is TRUE)

- use_weights:

  (optional) If FALSE, will ignore particle weights in the density
  estimate. If TRUE, will use the particle weights. (defaults to TRUE)

- mcmc:

  (optional) If TRUE, the user is indicating that the output is from an
  MCMC algorithm. This will set use_initial_points=FALSE and
  use_weights=FALSE no matter what the user sets these arguments to.
  (default is FALSE)

- filled:

  (optional) If TRUE, draws filled contours. If FALSE, draws contour
  lines. (default is FALSE)

- bins:

  (optional) The number of contour levels. (default is 10)

- n_grid:

  (optional) The number of grid points in each direction used to
  evaluate the density. (default is 100)

- bandwidth:

  (optional) The kernel bandwidth used in every frame: a single value,
  or c(x_bandwidth,y_bandwidth). (default is a rule-of-thumb bandwidth
  computed separately for each frame)

- show_points:

  (optional) If TRUE, overlays the points (sized by weight) on the
  contours. (default is FALSE)

- max_size:

  (optional) The maximum size of the points, if show_points is TRUE.
  (default=1)

- alpha:

  (optional) The transparency of the points, if show_points is TRUE.
  (default=0.1)

- xlimits:

  (optional) Input of the form c(start,end), which specifies the ends of
  the x-axis.

- ylimits:

  (optional) Input of the form c(start,end), which specifies the ends of
  the y-axis.

- default_title:

  (optional) If TRUE, will provide a default title for the figure,
  including the current frame. If FALSE, no title is used. (defaults to
  FALSE)

- duration:

  (optional) The duration of the animation. (defaults to producing an
  animation that uses 10 frames per second)

- animate_plot:

  (optional) If TRUE, will return an animation. If FALSE, returns a
  gganim object that can be further modified before animating. (defaults
  to TRUE)

- save_filename:

  (optional) If specified, the animation will be saved to a gif with
  this filename. (default is not to save)

- save_path:

  (optional) If specified along with save_filename, will save the gif to
  save_path/save_filename. (defaults to working directory)

## Value

An animated contour plot.
