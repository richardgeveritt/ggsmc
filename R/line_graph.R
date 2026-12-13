AncestorValue = Target = ExternalTarget = ParameterName = Parameter = Dimension = Value = Target = LogWeight = Iteration = ExternalIndex = Particle = Chain = Group = Lower = Upper = Mean = NULL

#' Plot line graph showing parameter value vs dimension from algorithm output.
#'
#' @param output Output from the SMC or EnK algorithm.
#' @param parameters The parameters we wish to be on the y-axis of the line graph.
#' @param indices (optional) A vector of the indices (values of the Dimension column) to plot, e.g. 1:50 or c(1,5,10). (default is to plot all indices)
#' @param target (optional) The target to plot. (default is to use all targets)
#' @param external_target (optional) The external target to plot. (default is to use all external targets, or to ignore if the column is not present)
#' @param use_initial_points (optional) If target is not specified and this argument is TRUE, will add the initial unweighted proposed points to the output to be plotted. (default is TRUE)
#' @param use_weights (optional) If FALSE, will ignore particle weights in the line graph. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param mcmc (optional) If TRUE, the user is indicating that the output is from an MCMC algorithm. This will set use_initial_points=FALSE and use_weights=FALSE no matter what the user sets these arguments to. (default is FALSE)
#' @param max_line_width (optional) The maximum size of the points in the plot. (default=1)
#' @param alpha (optional) The transparency of the lines in the plot. (default=0.1)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis.
#' @param intervals (optional) A vector c(lower,upper) of two probabilities, e.g. c(0.05,0.95). If given, instead of one line per point the plot shows, for each parameter, the weighted mean at each index and a band between the weighted quantiles lower and upper (see summarise_output for how these are computed). If target is not given, the last target is used (with MCMC output, every point of every chain is pooled). (default is NULL: one line per point, as without this argument)
#' @return A line graph in a ggplot figure.
#' @export
plot_time_series = function(output,
                                  parameters,
                                  indices=NULL,
                                  target=NULL,
                                  external_target=NULL,
                                  use_initial_points=TRUE,
                                  use_weights=TRUE,
                            mcmc=FALSE,
                                  max_line_width=1,
                                  alpha=0.1,
                                  xlimits=NULL,
                                  ylimits=NULL,
                                  intervals=NULL)
{
  check_required_arguments(match.call(),c("output","parameters"))

  if (!is.null(intervals) && ( !is.numeric(intervals) || (length(intervals)!=2) || any(intervals<0) || any(intervals>1) || (intervals[1]>=intervals[2]) ))
  {
    stop("intervals must be a vector c(lower,upper) of two probabilities, with lower < upper.")
  }
  check_parameters_in_output(output,parameters)

  if (!is.null(target) && !(target %in% output$Target))
  {
    stop('target not found in output.')
  }

  if (!is.null(external_target) && !("ExternalTarget" %in% names(output)))
  {
    stop("ExternalTarget column not found in output.")
  }

  if (mcmc==TRUE)
  {
    use_initial_points = FALSE
    use_weights = FALSE
  }

  target_data = extract_target_data(output,target,external_target,use_initial_points)
  output_to_use = target_data[[1]]
  target_parameters = target_data[[2]]

  output_to_use = poorman::filter(output_to_use,(ParameterName %in% parameters))

  if (!is.null(indices))
  {
    if (!is.numeric(indices))
    {
      stop("indices must be a numeric vector.")
    }
    missing_indices = setdiff(indices,unique(output_to_use$Dimension))
    if (length(missing_indices)==length(unique(indices)))
    {
      stop("None of the requested indices were found in output.")
    }
    if (length(missing_indices)>0)
    {
      warning(paste("The following indices were not found in output and are ignored: ",paste(missing_indices,collapse=", "),".",sep=""))
    }
    output_to_use = poorman::filter(output_to_use,(Dimension %in% indices))
  }

  if (!is.null(intervals))
  {
    return(plot_time_series_intervals(output_to_use,parameters,target,intervals,use_weights,mcmc,xlimits,ylimits))
  }

  if ( ("LogWeight" %in% names(output)) && (use_weights==TRUE) )
  {
    if ("ExternalIndex" %in% names(output_to_use))
    {
      if ("ExternalTarget" %in% names(output_to_use))
      {
        plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                           y=Value,
                                                           group=interaction(Iteration, Particle, ExternalIndex, ExternalTarget, Target, ParameterName),
                                                           colour=ParameterName,
                                                           linewidth=exp(LogWeight)))
      }
      else
      {
        plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                           y=Value,
                                                           group=interaction(Iteration, Particle, ExternalIndex, Target, ParameterName),
                                                           colour=ParameterName,
                                                           linewidth=exp(LogWeight)))
      }
    }
    else
    {
      if ("ExternalTarget" %in% names(output_to_use))
      {
        plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                           y=Value,
                                                           group=interaction(Iteration, Particle, ExternalTarget, Target, ParameterName),
                                                           colour=ParameterName,
                                                           linewidth=exp(LogWeight)))
      }
      else
      {
        plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                           y=Value,
                                                           group=interaction(Iteration, Particle, Target, ParameterName),
                                                           colour=ParameterName,
                                                           linewidth=exp(LogWeight)))
      }
    }
  }
  else
  {
    if ("Particle" %in% names(output_to_use))
    {
      if ("ExternalIndex" %in% names(output_to_use))
      {
        if ("ExternalTarget" %in% names(output_to_use))
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Particle, ExternalIndex, Target, ExternalTarget, ParameterName),
                                                             colour=ParameterName))
        }
        else
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Particle, ExternalIndex, Target, ParameterName),
                                                             colour=ParameterName))
        }
      }
      else
      {
        if ("ExternalTarget" %in% names(output_to_use))
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Particle, ExternalTarget, Target, ParameterName),
                                                             colour=ParameterName))
        }
        else
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Particle, Target, ParameterName),
                                                             colour=ParameterName))
        }
      }
    }
    else if ("Chain" %in% names(output_to_use))
    {
      if ("ExternalIndex" %in% names(output_to_use))
      {
        if ("ExternalTarget" %in% names(output_to_use))
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Chain, ExternalIndex, ExternalTarget, ParameterName),
                                                             colour=ParameterName))
        }
        else
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Chain, ExternalIndex, ParameterName),
                                                             colour=ParameterName))
        }
      }
      else
      {
        if ("ExternalTarget" %in% names(output_to_use))
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Chain, ExternalTarget, ParameterName),
                                                             colour=ParameterName))
        }
        else
        {
          plot = ggplot2::ggplot(output_to_use, ggplot2::aes(x=Dimension,
                                                             y=Value,
                                                             group=interaction(Iteration, Chain, ParameterName),
                                                             colour=ParameterName))
        }
      }
    }
    else
    {
      stop('output must contain a column named either "Particle" or "Chain".')
    }
  }

  # if (is.null(target) || (target_parameters=="") )
  # {
  #   default_title_for_plot = bquote("The evolution of"~.(parameter))
  # }
  # else
  # {
  #   default_title_for_plot = bquote("The evolution of"~.(parameter)~"("*.(target_parameters)*")")
  # }

  plot = plot +
    ggplot2::geom_line(show.legend=TRUE,alpha=alpha) +
    ggplot2::scale_linewidth(range = c(0,max_line_width)) +
    ggplot2::xlab("Index") #+
    #ggplot2::ylab(parameter_for_plot)

  # if (default_title)
  # {
  #   plot = plot + ggplot2::labs(title=default_title_for_plot)
  # }

  if ( (!is.null(xlimits)) && (is.numeric(xlimits)) && (is.vector(xlimits)) )
  {
    plot = plot + ggplot2::coord_cartesian(xlim=c(xlimits[1],xlimits[2]))
  }

  if ( (!is.null(ylimits)) && (is.numeric(ylimits)) && (is.vector(ylimits)) )
  {
    plot = plot + ggplot2::coord_cartesian(ylim=c(ylimits[1],ylimits[2]))
  }

  plot = plot +
    ggplot2::scale_color_discrete(name = "Parameter", labels = sort(parameters)) +
    ggplot2::guides(linewidth = "none") +
    ggplot2::guides(colour = ggplot2::guide_legend(override.aes = list(alpha = 1,linewidth=1)))

  return(plot)
}

# The weighted mean and a band between two weighted quantiles at each index,
# for plot_time_series with intervals given. output_to_use is the output
# already restricted to the parameters, indices, target and external target
# asked for.
plot_time_series_intervals = function(output_to_use,
                                      parameters,
                                      target,
                                      intervals,
                                      use_weights,
                                      mcmc,
                                      xlimits,
                                      ylimits)
{
  output_to_use = as.data.frame(output_to_use)

  # one target: the one asked for, or the last (with MCMC output, the chains
  # are pooled instead)
  if (is.null(target) && ("Target" %in% names(output_to_use)) && !mcmc)
  {
    output_to_use = output_to_use[output_to_use$Target==max(output_to_use$Target),,drop=FALSE]
  }

  summary = weighted_summary(output_to_use,c("ExternalTarget","ParameterName","Dimension"),intervals,use_weights)
  summary$Lower = summary[[paste("Q",100*intervals[1],sep="")]]
  summary$Upper = summary[[paste("Q",100*intervals[2],sep="")]]

  if ("ExternalTarget" %in% names(summary))
  {
    summary$Group = interaction(summary$ParameterName,summary$ExternalTarget)
  }
  else
  {
    summary$Group = summary$ParameterName
  }

  plot = ggplot2::ggplot(summary, ggplot2::aes(x=Dimension,group=Group)) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin=Lower,ymax=Upper,fill=ParameterName),alpha=0.3) +
    ggplot2::geom_line(ggplot2::aes(y=Mean,colour=ParameterName)) +
    ggplot2::scale_color_discrete(name = "Parameter") +
    ggplot2::scale_fill_discrete(name = "Parameter") +
    ggplot2::xlab("Index") +
    ggplot2::ylab("Value")

  if ( (!is.null(xlimits)) && (is.numeric(xlimits)) && (is.vector(xlimits)) )
  {
    plot = plot + ggplot2::coord_cartesian(xlim=c(xlimits[1],xlimits[2]))
  }

  if ( (!is.null(ylimits)) && (is.numeric(ylimits)) && (is.vector(ylimits)) )
  {
    plot = plot + ggplot2::coord_cartesian(ylim=c(ylimits[1],ylimits[2]))
  }

  return(plot)
}

#' Plot animated line graph showing parameter value vs dimension (revealed in the animation) from algorithm output.
#'
#' @param output Output from the SMC or EnK algorithm.
#' @param parameters The parameters we wish to be on the y-axis of the line graph.
#' @param indices (optional) A vector of the indices (values of the Dimension column) to plot, e.g. 1:50 or c(1,5,10). (default is to plot all indices)
#' @param target (optional) The target to plot. (default is to use all targets)
#' @param external_target (optional) The external target to plot. (default is to use all external targets, or to ignore if the column is not present)
#' @param use_initial_points (optional) If target is not specified and this argument is TRUE, will add the initial unweighted proposed points to the output to be plotted. (default is TRUE)
#' @param use_weights (optional) If FALSE, will ignore particle weights in the line graph. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param mcmc (optional) If TRUE, the user is indicating that the output is from an MCMC algorithm. This will set use_initial_points=FALSE and use_weights=FALSE no matter what the user sets these arguments to. (default is FALSE)
#' @param max_line_width (optional) The maximum size of the points in the plot. (default=1)
#' @param alpha (optional) The transparency of the lines in the plot. (default=0.1)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis.
#' @param duration (optional) The duration of the animation. (defaults to producing an animation that uses 10 frames per second)
#' @param animate_plot (optiional) If TRUE, will return an animation. If FALSE, returns a gganim object that can be further modified before animating. (defaults to FALSE)
#' @param save_filename (optional) If specified, the animation will be saved to a gif with this filename. (default is not to save)
#' @param save_path (optional) If specified along with save_filename, will save the gif to save_path/save_filename. (defaults to working directory)
#' @return An animated line graph, which successively adds points along the time axis.
#' @export
animate_reveal_time_series = function(output,
                                                  parameters,
                                                  indices=NULL,
                                                  target=NULL,
                                                  external_target=NULL,
                                                  use_initial_points=TRUE,
                                                  use_weights=TRUE,
                                      mcmc=FALSE,
                                                  max_line_width=1,
                                                  alpha=0.1,
                                                  xlimits=NULL,
                                                  ylimits=NULL,
                                                  duration=NULL,
                                                  animate_plot=TRUE,
                                                  save_filename=NULL,
                                                  save_path=NULL)
{
  check_required_arguments(match.call(),c("output","parameters"))

  p = plot_time_series(output = output,
                             parameters = parameters,
                             indices = indices,
                             target = target,
                             external_target = external_target,
                             use_initial_points = use_initial_points,
                             use_weights = use_weights,
                       mcmc = mcmc,
                             max_line_width = max_line_width,
                             alpha = alpha,
                             xlimits = xlimits,
                             ylimits = ylimits)
  to_animate = p + gganimate::transition_reveal(Dimension)

  if (is.null(indices))
  {
    nframes = length(unique(output$Dimension))
  }
  else
  {
    nframes = length(intersect(unique(indices),unique(output$Dimension)))
  }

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


#' Plot animated line graph showing parameter value vs dimension across targets from algorithm output.
#'
#' @param output Output from the SMC or EnK algorithm.
#' @param parameters The parameters we wish to be on the y-axis of the line graph.
#' @param indices (optional) A vector of the indices (values of the Dimension column) to plot, e.g. 1:50 or c(1,5,10). (default is to plot all indices)
#' @param target (optional) The target to plot. (default is to use all targets)
#' @param external_target (optional) The external target to plot. (default is to use all external targets, or to ignore if the column is not present)
#' @param use_initial_points (optional) If target is not specified and this argument is TRUE, will add the initial unweighted proposed points to the output to be plotted. (default is TRUE)
#' @param use_weights (optional) If FALSE, will ignore particle weights in the line graph. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param max_line_width (optional) The maximum size of the points in the plot. (default=1)
#' @param alpha (optional) The transparency of the lines in the plot. (default=0.1)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis.
#' @param duration (optional) The duration of the animation. (defaults to producing an animation that uses 10 frames per second)
#' @param animate_plot (optiional) If TRUE, will return an animation. If FALSE, returns a gganim object that can be further modified before animating. (defaults to FALSE)
#' @param save_filename (optional) If specified, the animation will be saved to a gif with this filename. (default is not to save)
#' @param save_path (optional) If specified along with save_filename, will save the gif to save_path/save_filename. (defaults to working directory)
#' @return An animated line graph, showing how the lines evolve through the sequence of targets.
#' @export
animate_time_series = function(output,
                                           parameters,
                                           indices=NULL,
                                           target=NULL,
                                           external_target=NULL,
                                           use_initial_points=TRUE,
                                           use_weights=TRUE,
                                           max_line_width=1,
                                           alpha=0.1,
                                           xlimits=NULL,
                                           ylimits=NULL,
                                           duration=NULL,
                                           animate_plot=TRUE,
                                           save_filename=NULL,
                                           save_path=NULL)
{
  check_required_arguments(match.call(),c("output","parameters"))

  p = plot_time_series(output = output,
                             parameters = parameters,
                             indices = indices,
                             target = target,
                             external_target = external_target,
                             use_initial_points = use_initial_points,
                             use_weights = use_weights,
                       mcmc = FALSE,
                             max_line_width = max_line_width,
                             alpha = alpha,
                             xlimits = xlimits,
                             ylimits = ylimits)

  if (!is.null(external_target) && is.null(target))
  {
    to_animate = p + gganimate::transition_manual(Target)
    nframes = length(unique(output$Target))
  }
  else if (is.null(external_target) && !is.null(target))
  {
    if ("ExternalTarget" %in% names(output))
    {
      to_animate = p + gganimate::transition_manual(ExternalTarget)
      nframes = length(unique(output$ExternalTarget))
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
    else
    {
      to_animate = p + gganimate::transition_manual(Target)
      nframes = length(unique(output$Target))
    }
  }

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
