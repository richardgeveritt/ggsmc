AncestorValue = Target = ExternalTarget = ParameterName = Parameter = Dimension = Value = Target = LogWeight = Iteration = ExternalIndex = Particle = Chain = ESS = Panel = Lower = Upper = Mean = NULL

# Normalised weights from log weights, computed stably (the largest log weight
# is subtracted before exponentiating). With log_weights NULL (output with no
# LogWeight column, such as the output of an ensemble Kalman method, or
# use_weights=FALSE), every point has the same weight.
normalise_log_weights <- function(log_weights, n)
{
  if (is.null(log_weights))
  {
    return(rep(1/n,n))
  }
  w = exp(log_weights - max(log_weights))
  return(w/sum(w))
}

# Weighted quantiles: for each probability p, the smallest value x such that
# the total weight of the values <= x is at least p (the inverse of the
# weighted empirical distribution function). With equal weights this is
# quantile(x, p, type=1).
weighted_quantile <- function(x, w, probs)
{
  ord = order(x)
  x = x[ord]
  cumulative = cumsum(w[ord])
  cumulative = cumulative/cumulative[length(cumulative)]
  # (a small tolerance, so that p equal to a cumulative weight up to rounding
  # picks that value, as type 1 does)
  return(vapply(probs, function(p) x[min(which(cumulative >= p - 1e-12))], numeric(1)))
}

# Split tidy output into the groups given by the columns in by (those of them
# present in the output), keeping the groups in order of those columns.
split_by_columns <- function(output, by)
{
  by = by[by %in% names(output)]
  if (length(by)==0)
  {
    return(list(list(keys=data.frame(row.names=1),rows=seq_len(nrow(output)))))
  }
  keys = output[,by,drop=FALSE]
  key_order = do.call(order,unname(as.list(keys)))
  key_string = do.call(paste,c(unname(as.list(keys)),sep="\r"))
  groups = split(key_order,factor(key_string[key_order],levels=unique(key_string[key_order])))
  return(lapply(groups, function(rows) list(keys=keys[rows[1],,drop=FALSE],rows=rows)))
}

# The weight of each row of output, normalised within its group.
group_weights <- function(output, rows, use_weights)
{
  if (use_weights && ("LogWeight" %in% names(output)))
  {
    return(normalise_log_weights(output$LogWeight[rows],length(rows)))
  }
  return(normalise_log_weights(NULL,length(rows)))
}

# Weighted mean and quantiles of Value for each group of output given by the
# columns in by; used by summarise_output and the intervals of
# plot_time_series.
weighted_summary <- function(output, by, probs, use_weights)
{
  groups = split_by_columns(output, by)
  rows = lapply(groups, function(group)
  {
    x = output$Value[group$rows]
    w = group_weights(output, group$rows, use_weights)
    mean = sum(w*x)
    quantiles = weighted_quantile(x, w, probs)
    # (paste would give "Q" for no probabilities)
    names(quantiles) = if (length(probs)>0) paste("Q",100*probs,sep="") else character(0)
    row = data.frame(group$keys,Mean=mean,SD=sqrt(sum(w*(x-mean)^2)),check.names=FALSE,row.names=NULL)
    if (length(probs)>0)
    {
      row = cbind(row,as.list(quantiles))
    }
    row$ESS = 1/sum(w^2)
    row
  })
  summary = do.call(rbind,rows)
  rownames(summary) = NULL
  return(summary)
}

#' Weighted summaries of each parameter from algorithm output.
#'
#' For each target (and external target, if present), each parameter and each
#' of its dimensions, the weighted mean, standard deviation and quantiles of
#' the points, and the effective sample size of their weights. Output with no
#' LogWeight column (such as the output of an ensemble Kalman method), output
#' from MCMC, or use_weights=FALSE, gives every point the same weight.
#'
#' The weights are normalised within each target. The standard deviation is
#' that of the weighted empirical distribution, \eqn{\sqrt{\sum_i w_i (x_i -
#' \bar{x})^2}}{sqrt(sum_i w_i (x_i - mean)^2)}, with no correction for bias.
#' The quantile for probability p is the smallest value at which the total
#' weight of the points at or below it reaches p (with equal weights, the
#' same as quantile(type=1)). The effective sample size is
#' \eqn{1/\sum_i w_i^2}{1/sum_i w_i^2} for normalised weights \eqn{w_i}.
#'
#' @param output Output from the SMC, importance sampling, EnK or MCMC algorithm, in tidy format.
#' @param parameters (optional) The parameters to summarise. (default is all parameters)
#' @param probs (optional) The probabilities of the quantiles to report. (default is c(0.025,0.5,0.975))
#' @param target (optional) The target to summarise. (default is all targets)
#' @param external_target (optional) The external target to summarise. (default is all external targets, or to ignore if the column is not present)
#' @param use_weights (optional) If FALSE, will ignore particle weights. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param mcmc (optional) If TRUE, the user is indicating that the output is from an MCMC algorithm: every point has the same weight, and the chains and iterations are pooled. (default is FALSE)
#' @return A data frame with one row per target (and external target), parameter and dimension: the columns ExternalTarget (if present), Target (if present), ParameterName and Dimension, then Mean, SD, a column per quantile (named Q2.5, Q50, Q97.5, ...) and ESS.
#' @export
summarise_output = function(output,
                            parameters=NULL,
                            probs=c(0.025,0.5,0.975),
                            target=NULL,
                            external_target=NULL,
                            use_weights=TRUE,
                            mcmc=FALSE)
{
  check_required_arguments(match.call(),c("output"))

  if (!all(c("ParameterName","Dimension","Value") %in% names(output)))
  {
    stop('Require tidy data with columns "ParameterName", "Dimension" and "Value" as input to this function.')
  }

  if (!is.numeric(probs) || any(probs<0) || any(probs>1))
  {
    stop("probs must be a numeric vector of probabilities, between 0 and 1.")
  }

  if (!is.null(target) && !(target %in% output$Target))
  {
    stop('Specified target not found in output.')
  }

  if (!is.null(external_target) && !("ExternalTarget" %in% names(output)))
  {
    stop("ExternalTarget column not found in output.")
  }

  if (is.null(parameters))
  {
    parameters = unique(output$ParameterName)
  }
  check_parameters_in_output(output,parameters)

  if (mcmc==TRUE)
  {
    use_weights = FALSE
  }

  output_to_use = as.data.frame(extract_target_data(output,target,external_target,FALSE)[[1]])
  output_to_use = output_to_use[output_to_use$ParameterName %in% parameters,,drop=FALSE]

  # With MCMC output, every stored point of every chain is pooled; otherwise
  # each target (and external target) is summarised separately.
  by = if (mcmc) c("ExternalTarget","ParameterName","Dimension") else c("ExternalTarget","Target","ParameterName","Dimension")
  return(weighted_summary(output_to_use,by,probs,use_weights))
}

#' Plot the effective sample size of the weights at each target from algorithm output.
#'
#' The effective sample size of the normalised weights \eqn{w_i} of the points
#' at a target is \eqn{1/\sum_i w_i^2}{1/sum_i w_i^2}: the number of equally
#' weighted points that would give an estimate of the same variance, roughly.
#' It is N for N equal weights and 1 when one point has all the weight. In
#' SMC, a fall in the effective sample size shows where successive targets
#' are far apart (and where the algorithm resampled, if it resamples when the
#' effective sample size falls below a threshold). Output with no LogWeight
#' column (such as the output of an ensemble Kalman method, whose members are
#' equally weighted) gives the number of points at each target.
#'
#' @param output Output from the SMC, importance sampling or EnK algorithm, in tidy format.
#' @param external_target (optional) The external target to plot. (default is to use all external targets, each in its own colour, or to ignore if the column is not present)
#' @param relative (optional) If TRUE, plots the effective sample size divided by the number of points. (default is FALSE)
#' @param use_weights (optional) If FALSE, will ignore particle weights, giving the number of points at each target. (defaults to TRUE)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis.
#' @param default_title (optional) If TRUE, will provide a default title for the figure. If FALSE, no title is used. (defaults to FALSE)
#' @return A line graph of the effective sample size against the target, in a ggplot figure.
#' @export
plot_ess = function(output,
                    external_target=NULL,
                    relative=FALSE,
                    use_weights=TRUE,
                    xlimits=NULL,
                    ylimits=NULL,
                    default_title=FALSE)
{
  check_required_arguments(match.call(),c("output"))

  if (!("Target" %in% names(output)))
  {
    stop('Require tidy data with column "Target" as input to this function.')
  }

  if (!is.null(external_target) && !("ExternalTarget" %in% names(output)))
  {
    stop("ExternalTarget column not found in output.")
  }

  output_to_use = as.data.frame(extract_target_data(output,NULL,external_target,FALSE)[[1]])

  # In tidy output each point has one row per parameter and dimension, all
  # with the same weight: keep one row per point.
  point_columns = intersect(c("ExternalTarget","Target","ExternalIndex","Iteration","Particle","Chain"),names(output_to_use))
  output_to_use = output_to_use[!duplicated(output_to_use[,point_columns,drop=FALSE]),,drop=FALSE]

  groups = split_by_columns(output_to_use,c("ExternalTarget","Target"))
  ess = do.call(rbind,lapply(groups, function(group)
  {
    w = group_weights(output_to_use,group$rows,use_weights)
    value = 1/sum(w^2)
    if (relative)
    {
      value = value/length(group$rows)
    }
    data.frame(group$keys,ESS=value,row.names=NULL)
  }))

  if ("ExternalTarget" %in% names(ess) && (length(unique(ess$ExternalTarget))>1))
  {
    ess$ExternalTarget = factor(ess$ExternalTarget)
    plot = ggplot2::ggplot(ess, ggplot2::aes(x=Target,y=ESS,colour=ExternalTarget,group=ExternalTarget)) +
      ggplot2::scale_color_discrete(name = "External target")
  }
  else
  {
    plot = ggplot2::ggplot(ess, ggplot2::aes(x=Target,y=ESS))
  }

  plot = plot +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::expand_limits(y=0) +
    ggplot2::scale_x_continuous(breaks = integer_breaks()) +
    ggplot2::xlab("Target") +
    ggplot2::ylab(if (relative) "ESS / number of points" else "ESS")

  if (default_title)
  {
    plot = plot + ggplot2::labs(title="The effective sample size at each target")
  }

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

#' Plot the weighted mean and quantiles of each variable against the target, as for the output of a filter.
#'
#' In the output of a particle filter or an ensemble Kalman filter, each
#' target is a time step, so this plots the filtering distribution over time:
#' for each parameter and dimension (each in its own panel), the weighted mean
#' of the points at each target, with a band between two weighted quantiles.
#' It can be used in the same way for any output with several targets, such
#' as the sequence of targets of an SMC sampler. The means and quantiles are
#' those of summarise_output. Output with no LogWeight column (such as the
#' output of an ensemble Kalman method) is treated as equally weighted.
#'
#' @param output Output from the SMC (including particle filter) or EnK algorithm, in tidy format.
#' @param parameters The parameters to plot.
#' @param dimensions (optional) A vector of the dimensions to plot, e.g. 1:2. (default is to plot all dimensions of each parameter)
#' @param intervals (optional) A vector c(lower,upper) of two probabilities, giving the quantiles at the ends of the band, or NULL for no band. (default is c(0.05,0.95))
#' @param external_target (optional) The external target to plot. (default is to use all external targets, each in its own colour, or to ignore if the column is not present)
#' @param use_weights (optional) If FALSE, will ignore particle weights. If TRUE, will use the particle weights. (defaults to TRUE)
#' @param xlimits (optional) Input of the form c(start,end), which specifies the ends of the x-axis.
#' @param ylimits (optional) Input of the form c(start,end), which specifies the ends of the y-axis (of every panel).
#' @param default_title (optional) If TRUE, will provide a default title for the figure. If FALSE, no title is used. (defaults to FALSE)
#' @return A ggplot figure with one panel per parameter and dimension.
#' @export
plot_filter = function(output,
                       parameters,
                       dimensions=NULL,
                       intervals=c(0.05,0.95),
                       external_target=NULL,
                       use_weights=TRUE,
                       xlimits=NULL,
                       ylimits=NULL,
                       default_title=FALSE)
{
  check_required_arguments(match.call(),c("output","parameters"))
  check_parameters_in_output(output,parameters)

  if (!("Target" %in% names(output)))
  {
    stop('Require tidy data with column "Target" as input to this function.')
  }

  if (!is.null(intervals) && ( !is.numeric(intervals) || (length(intervals)!=2) || any(intervals<0) || any(intervals>1) || (intervals[1]>=intervals[2]) ))
  {
    stop("intervals must be a vector c(lower,upper) of two probabilities, with lower < upper, or NULL.")
  }

  if (!is.null(external_target) && !("ExternalTarget" %in% names(output)))
  {
    stop("ExternalTarget column not found in output.")
  }

  output_to_use = as.data.frame(extract_target_data(output,NULL,external_target,FALSE)[[1]])
  output_to_use = output_to_use[output_to_use$ParameterName %in% parameters,,drop=FALSE]

  if (!is.null(dimensions))
  {
    if (!is.numeric(dimensions))
    {
      stop("dimensions must be a numeric vector.")
    }
    if (!any(dimensions %in% output_to_use$Dimension))
    {
      stop(paste("None of the requested dimensions were found in output. Available dimensions are: ",
                 paste(sort(unique(output_to_use$Dimension)),collapse=", "),".",sep=""))
    }
    output_to_use = output_to_use[output_to_use$Dimension %in% dimensions,,drop=FALSE]
  }

  probs = if (is.null(intervals)) numeric(0) else intervals
  summary = weighted_summary(output_to_use,c("ExternalTarget","Target","ParameterName","Dimension"),probs,use_weights)

  # one panel per parameter and dimension, labelled as parameter[dimension]
  # when the parameter has several dimensions
  several = tapply(summary$Dimension,summary$ParameterName,function(d) length(unique(d))>1)
  summary$Panel = ifelse(several[summary$ParameterName],
                         paste(summary$ParameterName,"[",summary$Dimension,"]",sep=""),
                         summary$ParameterName)
  panel_order = unique(summary$Panel[order(match(summary$ParameterName,parameters),summary$Dimension)])
  summary$Panel = factor(summary$Panel,levels=panel_order)

  if (!is.null(intervals))
  {
    summary$Lower = summary[[paste("Q",100*intervals[1],sep="")]]
    summary$Upper = summary[[paste("Q",100*intervals[2],sep="")]]
  }

  coloured = ("ExternalTarget" %in% names(summary)) && (length(unique(summary$ExternalTarget))>1)
  if (coloured)
  {
    summary$ExternalTarget = factor(summary$ExternalTarget)
    plot = ggplot2::ggplot(summary, ggplot2::aes(x=Target,group=ExternalTarget,colour=ExternalTarget,fill=ExternalTarget)) +
      ggplot2::scale_color_discrete(name = "External target") +
      ggplot2::scale_fill_discrete(name = "External target")
  }
  else
  {
    plot = ggplot2::ggplot(summary, ggplot2::aes(x=Target))
  }

  if (!is.null(intervals))
  {
    if (coloured)
      plot = plot + ggplot2::geom_ribbon(ggplot2::aes(ymin=Lower,ymax=Upper),alpha=0.3,colour=NA)
    else
      plot = plot + ggplot2::geom_ribbon(ggplot2::aes(ymin=Lower,ymax=Upper),alpha=0.3,fill="steelblue")
  }

  if (coloured)
    plot = plot + ggplot2::geom_line(ggplot2::aes(y=Mean))
  else
    plot = plot + ggplot2::geom_line(ggplot2::aes(y=Mean),colour="steelblue4")

  plot = plot +
    ggplot2::facet_wrap(~Panel,scales="free_y") +
    ggplot2::scale_x_continuous(breaks = integer_breaks()) +
    ggplot2::xlab("Target") +
    ggplot2::ylab("Value")

  if (default_title)
  {
    if (is.null(intervals))
      plot = plot + ggplot2::labs(title="The weighted mean at each target")
    else
      plot = plot + ggplot2::labs(title=paste("The weighted mean and ",100*intervals[1],"%-",100*intervals[2],"% quantiles at each target",sep=""))
  }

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
