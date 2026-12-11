AncestorValue = Target = ExternalTarget = ParameterName = Parameter = Dimension = Value = Target = LogWeight = Iteration = ExternalIndex = Particle = Chain = NULL

# Rule-of-thumb bandwidth for a weighted two-dimensional Gaussian kernel density
# estimate, using weighted standard deviations and the effective sample size.
# If bandwidth is supplied, it is used instead (recycled to length 2).
kde2d_bandwidth = function(x,
                           y,
                           weights,
                           bandwidth=NULL)
{
  weights = weights/sum(weights)

  if (is.null(bandwidth))
  {
    ess = 1/sum(weights^2)
    weighted_sd = function(v) { m = sum(weights*v); sqrt(sum(weights*(v-m)^2)) }
    bandwidth = 1.06*c(weighted_sd(x),weighted_sd(y))*ess^(-1/5)
  }
  else
  {
    bandwidth = rep(bandwidth,length.out=2)
  }

  if (any(!is.finite(bandwidth)) || any(bandwidth<=0))
  {
    stop("Cannot compute a contour plot: the points have no spread in at least one direction. Supply a positive bandwidth.",call.=FALSE)
  }

  return(bandwidth)
}

# Default grid limits for a kernel density estimate. The grid is based on points
# with non-negligible weight, so that the plot is not dominated by empty space
# around particles that contribute nothing to the density.
kde2d_limits = function(x,
                        y,
                        weights,
                        bandwidth)
{
  contributing = weights > 1e-3*max(weights)
  list(x=range(x[contributing]) + c(-3,3)*bandwidth[1],
       y=range(y[contributing]) + c(-3,3)*bandwidth[2])
}

# Weighted two-dimensional Gaussian kernel density estimate on a regular grid.
weighted_kde2d = function(x,
                          y,
                          weights,
                          bandwidth,
                          xlimits,
                          ylimits,
                          n_grid)
{
  weights = weights/sum(weights)

  grid_x = seq(xlimits[1],xlimits[2],length.out=n_grid)
  grid_y = seq(ylimits[1],ylimits[2],length.out=n_grid)

  kernel_x = stats::dnorm(outer(grid_x,x,"-")/bandwidth[1])/bandwidth[1]
  kernel_y = stats::dnorm(outer(grid_y,y,"-")/bandwidth[2])/bandwidth[2]

  density = kernel_x %*% (weights*t(kernel_y))

  data.frame(x=rep(grid_x,times=n_grid),
             y=rep(grid_y,each=n_grid),
             density=as.vector(density))
}

# Check the arguments common to plot_contour and animate_contour, and extract the
# points to be used: a data frame with columns x, y, weight, plus Target and
# ExternalTarget where present.
prepare_contour_points = function(output,
                                  x_parameter,
                                  x_dimension,
                                  y_parameter,
                                  y_dimension,
                                  target,
                                  external_target,
                                  use_initial_points,
                                  use_weights)
{
  if (!("Value" %in% names(output)))
  {
    stop('Require tidy data with column "Value" as input to this function.')
  }

  check_parameters_in_output(output,c(x_parameter,y_parameter),c(x_dimension,y_dimension))

  if (!is.null(target) && !(target %in% output$Target))
  {
    stop('target not found in output.')
  }

  if (!is.null(external_target) && !("ExternalTarget" %in% names(output)))
  {
    stop("ExternalTarget column not found in output.")
  }

  target_data = extract_target_data(output,target,external_target,use_initial_points)
  output_to_use = target_data[[1]]
  target_parameters = target_data[[2]]

  new_variable_names = paste(output_to_use$ParameterName,"_",output_to_use$Dimension,sep="")
  output_to_use = subset(output_to_use,select = -c(ParameterName,Dimension))
  output_to_use$Parameter = new_variable_names
  output_to_use = poorman::distinct(output_to_use)
  output_to_use = poorman::pivot_wider(output_to_use,names_from=Parameter,values_from=Value)

  x_column = paste(x_parameter,"_",x_dimension,sep="")
  y_column = paste(y_parameter,"_",y_dimension,sep="")

  points = data.frame(x=as.numeric(output_to_use[[x_column]]),
                      y=as.numeric(output_to_use[[y_column]]))

  if ( ("LogWeight" %in% names(output_to_use)) && (use_weights==TRUE) )
  {
    points$log_weight = as.numeric(output_to_use$LogWeight)
  }
  else
  {
    points$log_weight = 0
  }

  for (column in c("Target","ExternalTarget"))
  {
    if (column %in% names(output_to_use))
    {
      points[[column]] = as.vector(output_to_use[[column]])
    }
  }

  return(list(points=points,target_parameters=target_parameters))
}

# Add contour (and optionally point) layers, axis labels and limits to a plot
# whose data has columns x, y and density, and whose point data has columns x, y
# and weight.
add_contour_layers = function(plot,
                              points,
                              x_parameter,
                              x_dimension,
                              y_parameter,
                              y_dimension,
                              filled,
                              bins,
                              show_points,
                              max_size,
                              alpha)
{
  if (filled)
  {
    plot = plot + ggplot2::geom_contour_filled(bins=bins) +
      ggplot2::guides(fill="none")
  }
  else
  {
    plot = plot + ggplot2::geom_contour(bins=bins)
  }

  if (show_points)
  {
    plot = plot + ggplot2::geom_point(data=points,
                                      ggplot2::aes(x=.data$x,y=.data$y,size=.data$weight),
                                      inherit.aes=FALSE,
                                      stroke=0,
                                      alpha=alpha,
                                      show.legend=FALSE) +
      ggplot2::scale_size_area(max_size = max_size)
  }

  plot +
    ggplot2::xlab(bquote(.(x_parameter)[.(x_dimension)])) +
    ggplot2::ylab(bquote(.(y_parameter)[.(y_dimension)]))
}

#' A contour plot of the joint density of two variables.
#'
#' The density is estimated using a (weighted) two-dimensional Gaussian kernel density estimate.
#'
#' @param output Output from the SMC or EnK algorithm.
#' @param x_parameter The parameter indexed by the x-axis.
#' @param x_dimension (optional) The dimension of the x-parameter. (default is 1)
#' @param y_parameter The parameter indexed by the y-axis.
#' @param y_dimension (optional) The dimension of the y-parameter. (default is 1)
#' @param target (optional) The index of the target we wish to plot. (default is to use all targets)
#' @param external_target (optional) The index of the external target to plot. (default is to use all external targets, or to ignore if the column is not present)
#' @param use_initial_points (optional) If target is not specified and this argument is TRUE, will add the initial unweighted proposed points to the output to be plotted. (default is TRUE)
#' @param use_weights (optional) If FALSE, will ignore particle weights in the density estimate. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param mcmc (optional) If TRUE, the user is indicating that the output is from an MCMC algorithm. This will set use_initial_points=FALSE and use_weights=FALSE no matter what the user sets these arguments to. (default is FALSE)
#' @param filled (optional) If TRUE, draws filled contours. If FALSE, draws contour lines. (default is FALSE)
#' @param bins (optional) The number of contour levels. (default is 10)
#' @param n_grid (optional) The number of grid points in each direction used to evaluate the density. (default is 100)
#' @param bandwidth (optional) The kernel bandwidth: a single value, or c(x_bandwidth,y_bandwidth). (default is a rule-of-thumb bandwidth based on the weighted standard deviation and effective sample size)
#' @param show_points (optional) If TRUE, overlays the points (sized by weight) on the contours. (default is FALSE)
#' @param max_size (optional) The maximum size of the points, if show_points is TRUE. (default=1)
#' @param alpha (optional) The transparency of the points, if show_points is TRUE. (default=0.1)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis.
#' @param default_title (optional) If TRUE, will provide a default title for the figure. If FALSE, no title is used. (defaults to FALSE)
#' @return A contour plot in a ggplot figure.
#' @export
plot_contour = function(output,
                        x_parameter,
                        x_dimension=1,
                        y_parameter,
                        y_dimension=1,
                        target=NULL,
                        external_target=NULL,
                        use_initial_points=TRUE,
                        use_weights=TRUE,
                        mcmc=FALSE,
                        filled=FALSE,
                        bins=10,
                        n_grid=100,
                        bandwidth=NULL,
                        show_points=FALSE,
                        max_size=1,
                        alpha=0.1,
                        xlimits=NULL,
                        ylimits=NULL,
                        default_title=FALSE)
{
  check_required_arguments(match.call(),c("output","x_parameter","y_parameter"))

  if (mcmc==TRUE)
  {
    use_initial_points = FALSE
    use_weights = FALSE
  }

  prepared = prepare_contour_points(output,x_parameter,x_dimension,y_parameter,y_dimension,
                                    target,external_target,use_initial_points,use_weights)
  points = prepared$points
  target_parameters = prepared$target_parameters

  weights = exp(points$log_weight - max(points$log_weight))
  points$weight = weights/sum(weights)

  bandwidth = kde2d_bandwidth(points$x,points$y,weights,bandwidth)
  limits = kde2d_limits(points$x,points$y,weights,bandwidth)
  if (is.null(xlimits)) xlimits = limits$x
  if (is.null(ylimits)) ylimits = limits$y

  density_grid = weighted_kde2d(points$x,points$y,weights,bandwidth,xlimits,ylimits,n_grid)

  plot = ggplot2::ggplot(density_grid, ggplot2::aes(x=.data$x, y=.data$y, z=.data$density))

  plot = add_contour_layers(plot,points,x_parameter,x_dimension,y_parameter,y_dimension,
                            filled,bins,show_points,max_size,alpha)

  if (default_title)
  {
    if (is.null(target) || (target_parameters=="") )
    {
      default_title_for_plot = bquote("Contour plot of"~.(x_parameter)[.(x_dimension)]~"and"~.(y_parameter)[.(y_dimension)])
    }
    else
    {
      default_title_for_plot = bquote("Contour plot of"~.(x_parameter)[.(x_dimension)]~"and"~.(y_parameter)[.(y_dimension)]~"("*.(target_parameters)*")")
    }
    plot = plot + ggplot2::labs(title=default_title_for_plot)
  }

  return(plot)
}

#' An animated contour plot of the joint density of two variables across targets.
#'
#' For each frame of the animation (each target, or each external target), the density is estimated using a (weighted) two-dimensional Gaussian kernel density estimate, evaluated on a grid common to all frames. Each frame's density is scaled by its maximum before the contours are drawn, so the contour levels are relative to the peak of the density in that frame: this shows the shape of the density in every frame, including diffuse early targets.
#'
#' @param output Output from the SMC or EnK algorithm.
#' @param x_parameter The parameter indexed by the x-axis.
#' @param x_dimension (optional) The dimension of the x-parameter. (default is 1)
#' @param y_parameter The parameter indexed by the y-axis.
#' @param y_dimension (optional) The dimension of the y-parameter. (default is 1)
#' @param target (optional) If specified, will fix to this target, and animate over ExternalTarget (if present in output).
#' @param external_target (optional) If specified, will fix to this external_target, and animate over Target.
#' @param use_initial_points (optional) If target is not specified and this argument is TRUE, will add the initial unweighted proposed points to the output to be plotted. (default is TRUE)
#' @param use_weights (optional) If FALSE, will ignore particle weights in the density estimate. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param mcmc (optional) If TRUE, the user is indicating that the output is from an MCMC algorithm. This will set use_initial_points=FALSE and use_weights=FALSE no matter what the user sets these arguments to. (default is FALSE)
#' @param filled (optional) If TRUE, draws filled contours. If FALSE, draws contour lines. (default is FALSE)
#' @param bins (optional) The number of contour levels. (default is 10)
#' @param n_grid (optional) The number of grid points in each direction used to evaluate the density. (default is 100)
#' @param bandwidth (optional) The kernel bandwidth used in every frame: a single value, or c(x_bandwidth,y_bandwidth). (default is a rule-of-thumb bandwidth computed separately for each frame)
#' @param show_points (optional) If TRUE, overlays the points (sized by weight) on the contours. (default is FALSE)
#' @param max_size (optional) The maximum size of the points, if show_points is TRUE. (default=1)
#' @param alpha (optional) The transparency of the points, if show_points is TRUE. (default=0.1)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis.
#' @param default_title (optional) If TRUE, will provide a default title for the figure, including the current frame. If FALSE, no title is used. (defaults to FALSE)
#' @param duration (optional) The duration of the animation. (defaults to producing an animation that uses 10 frames per second)
#' @param animate_plot (optional) If TRUE, will return an animation. If FALSE, returns a gganim object that can be further modified before animating. (defaults to TRUE)
#' @param save_filename (optional) If specified, the animation will be saved to a gif with this filename. (default is not to save)
#' @param save_path (optional) If specified along with save_filename, will save the gif to save_path/save_filename. (defaults to working directory)
#' @return An animated contour plot.
#' @export
animate_contour = function(output,
                           x_parameter,
                           x_dimension=1,
                           y_parameter,
                           y_dimension=1,
                           target=NULL,
                           external_target=NULL,
                           use_initial_points=TRUE,
                           use_weights=TRUE,
                           mcmc=FALSE,
                           filled=FALSE,
                           bins=10,
                           n_grid=100,
                           bandwidth=NULL,
                           show_points=FALSE,
                           max_size=1,
                           alpha=0.1,
                           xlimits=NULL,
                           ylimits=NULL,
                           default_title=FALSE,
                           duration=NULL,
                           animate_plot=TRUE,
                           save_filename=NULL,
                           save_path=NULL)
{
  check_required_arguments(match.call(),c("output","x_parameter","y_parameter"))

  # Decide which variable to animate over.
  if (!is.null(external_target) && is.null(target))
  {
    frame_variable = "Target"
  }
  else if (is.null(external_target) && !is.null(target))
  {
    if ("ExternalTarget" %in% names(output))
    {
      frame_variable = "ExternalTarget"
    }
    else
    {
      stop("ExternalTarget not specified in output, so cannot animate over it.")
    }
  }
  else if (!is.null(external_target) && !is.null(target))
  {
    stop("Both target and external_target are specified, so no animation to be done.")
  }
  else
  {
    if ("ExternalTarget" %in% names(output))
    {
      stop("Neither target nor external_target are specified: must specify one or the other when ExternalTarget is present in output.")
    }
    frame_variable = "Target"
  }

  if (!(frame_variable %in% names(output)))
  {
    stop(paste(frame_variable,"column not found in output, so cannot animate over it."))
  }

  if (mcmc==TRUE)
  {
    use_initial_points = FALSE
    use_weights = FALSE
  }

  prepared = prepare_contour_points(output,x_parameter,x_dimension,y_parameter,y_dimension,
                                    target,external_target,use_initial_points,use_weights)
  points = prepared$points

  frames = sort(unique(points[[frame_variable]]))
  frame_points = lapply(frames,function(frame) { points[points[[frame_variable]]==frame,] })

  # Weights and bandwidth are computed separately for each frame.
  bandwidths = list()
  for (i in seq_along(frames))
  {
    log_weight = frame_points[[i]]$log_weight
    weights = exp(log_weight - max(log_weight))
    frame_points[[i]]$weight = weights/sum(weights)
    bandwidths[[i]] = tryCatch(kde2d_bandwidth(frame_points[[i]]$x,frame_points[[i]]$y,weights,bandwidth),
                               error=function(e) { stop(paste(frame_variable," ",frames[i],": ",conditionMessage(e),sep=""),call.=FALSE) })
  }

  # The grid is common to all frames.
  if (is.null(xlimits) || is.null(ylimits))
  {
    limits = lapply(seq_along(frames),function(i) { kde2d_limits(frame_points[[i]]$x,frame_points[[i]]$y,frame_points[[i]]$weight,bandwidths[[i]]) })
    if (is.null(xlimits)) xlimits = range(unlist(lapply(limits,function(l) { l$x })))
    if (is.null(ylimits)) ylimits = range(unlist(lapply(limits,function(l) { l$y })))
  }

  density_grid = do.call(rbind,lapply(seq_along(frames),function(i)
  {
    grid = weighted_kde2d(frame_points[[i]]$x,frame_points[[i]]$y,frame_points[[i]]$weight,
                          bandwidths[[i]],xlimits,ylimits,n_grid)
    # Scale each frame's density by its maximum, so that every frame shows the full
    # set of contour levels (otherwise diffuse early targets fall below the lowest level).
    grid$density = grid$density/max(grid$density)
    grid[[frame_variable]] = frames[i]
    grid
  }))

  points = do.call(rbind,frame_points)

  plot = ggplot2::ggplot(density_grid, ggplot2::aes(x=.data$x, y=.data$y, z=.data$density,
                                                    group=.data[[frame_variable]]))

  plot = add_contour_layers(plot,points,x_parameter,x_dimension,y_parameter,y_dimension,
                            filled,bins,show_points,max_size,alpha)

  if (default_title)
  {
    plot = plot + ggplot2::labs(title=bquote("Contour plot of"~.(x_parameter)[.(x_dimension)]~"and"~.(y_parameter)[.(y_dimension)]~"("*.(frame_variable)~"{current_frame})"))
  }

  if (frame_variable=="Target")
  {
    to_animate = plot + gganimate::transition_manual(Target)
  }
  else
  {
    to_animate = plot + gganimate::transition_manual(ExternalTarget)
  }

  nframes = length(frames)

  if (animate_plot)
  {
    if (is.null(duration))
    {
      animated = gganimate::animate(to_animate,nframes=nframes)
    }
    else
    {
      animated = gganimate::animate(to_animate,nframes=nframes,duration=duration)
    }

    if (!is.null(save_filename))
    {
      if (is.null(save_path))
      {
        gganimate::anim_save(filename=save_filename,animation=animated)
      }
      else
      {
        gganimate::anim_save(filename=save_filename,animation=animated,path=save_path)
      }
    }

    return(animated)
  }
  else
  {
    if (!is.null(save_filename))
    {
      stop("Cannot save, since plot not animated.")
    }
    else
    {
      return(to_animate)
    }
  }
}
