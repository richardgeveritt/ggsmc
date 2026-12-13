# Output of an ensemble Kalman method, in the form ilike's load_enk_output
# gives: no LogWeight or AncestorIndex column, every member equally weighted.
enk_like_output = function(members = 20, targets = 3)
{
  set.seed(1)
  grid = expand.grid(Dimension = 1:2, Particle = 1:members, Target = 1:targets)
  data.frame(ExternalIndex = 1, Target = grid$Target, Time = 0, NormalisingConstant = 0,
             ISESS = members, TargetParameters = "", Iteration = 1,
             Particle = grid$Particle, ParameterName = "x", Dimension = grid$Dimension,
             Value = stats::rnorm(nrow(grid), mean = grid$Target))
}

test_that("weighted quantiles with equal weights are quantile(type = 1)", {
  x = c(3.1, -2, 7, 0.5, 4, 4, 11)
  probs = c(0, 0.025, 0.2, 0.5, 0.9, 1)
  expect_equal(ggsmc:::weighted_quantile(x, rep(1, length(x)), probs),
               unname(stats::quantile(x, probs, type = 1)))
})

test_that("summarise_output gives the weighted mean, SD and ESS at each target", {
  output = as.data.frame(mixture_25_particles)
  summary = summarise_output(output)
  expect_equal(nrow(summary), length(unique(output$Target)))
  expect_true(all(c("Target", "ParameterName", "Dimension", "Mean", "SD", "Q2.5", "Q50", "Q97.5", "ESS") %in% names(summary)))
  for (t in unique(output$Target))
  {
    a = output[output$Target == t, ]
    w = exp(a$LogWeight) / sum(exp(a$LogWeight))
    row = summary[summary$Target == t, ]
    expect_equal(row$Mean, sum(w * a$Value))
    expect_equal(row$SD, sqrt(sum(w * (a$Value - sum(w * a$Value))^2)))
    # (the algorithm's own ESS column, written to 6 significant figures)
    expect_equal(row$ESS, a$ISESS[1], tolerance = 1e-4)
  }
})

test_that("summarise_output treats output with no LogWeight column (EnK) as equally weighted", {
  output = enk_like_output()
  summary = summarise_output(output, probs = c(0.1, 0.9), target = 2)
  expect_equal(nrow(summary), 2)
  a = output[output$Target == 2 & output$Dimension == 1, ]
  expect_equal(summary$Mean[summary$Dimension == 1], mean(a$Value))
  expect_equal(summary$Q10[summary$Dimension == 1], unname(stats::quantile(a$Value, 0.1, type = 1)))
  expect_equal(summary$ESS, c(20, 20))
})

test_that("summarise_output with use_weights = FALSE or mcmc = TRUE ignores the weights", {
  output = as.data.frame(mixture_25_particles)
  unweighted = summarise_output(output, target = 1, use_weights = FALSE)
  expect_equal(unweighted$Mean, mean(output$Value[output$Target == 1]))
  expect_equal(unweighted$ESS, 25)
  pooled = summarise_output(output, mcmc = TRUE)
  expect_equal(nrow(pooled), 1)
  expect_false("Target" %in% names(pooled))
  expect_equal(pooled$Mean, mean(output$Value))
})

test_that("summarise_output refuses what it cannot summarise", {
  output = as.data.frame(mixture_25_particles)
  expect_error(summarise_output(), "required argument")
  expect_error(summarise_output(output, parameters = "nope"), "not found in output")
  expect_error(summarise_output(output, probs = 1.5), "probs must be")
  expect_error(summarise_output(output, target = 99), "target not found")
})

test_that("plot_ess plots the effective sample size at each target", {
  output = as.data.frame(sir_cwna_model)
  plot = plot_ess(output)
  expect_s3_class(plot, "ggplot")
  data = plot$data
  expect_equal(data$Target, sort(unique(output$Target)))
  isess = as.vector(tapply(output$ISESS, output$Target, function(x) x[1]))
  expect_equal(data$ESS, unname(isess), tolerance = 1e-4)
  relative = plot_ess(output, relative = TRUE)$data
  expect_equal(relative$ESS, data$ESS / 100)
})

test_that("plot_ess gives the ensemble size for EnK output", {
  plot = plot_ess(enk_like_output(members = 20, targets = 3))
  expect_equal(plot$data$ESS, c(20, 20, 20))
  expect_error(plot_ess(enk_like_output()[, names(enk_like_output()) != "Target"]), "Target")
})

test_that("plot_time_series with intervals plots the weighted mean and quantiles of the last target", {
  output = as.data.frame(sir_cwna_model)
  plot = plot_time_series(output, parameters = "x", intervals = c(0.05, 0.95))
  expect_s3_class(plot, "ggplot")
  last = summarise_output(output, probs = c(0.05, 0.95), target = max(output$Target))
  expect_equal(plot$data$Mean, last$Mean)
  expect_equal(plot$data$Lower, last$Q5)
  expect_equal(plot$data$Upper, last$Q95)
  chosen = plot_time_series(output, parameters = "x", target = 3, intervals = c(0.05, 0.95))
  expect_equal(chosen$data$Mean, summarise_output(output, target = 3)$Mean)
  expect_error(plot_time_series(output, parameters = "x", intervals = c(0.9, 0.1)), "intervals must be")
  expect_error(plot_time_series(output, parameters = "x", intervals = 0.5), "intervals must be")
})

test_that("plot_time_series with intervals works on EnK output and on output with an ExternalTarget column", {
  enk = enk_like_output()
  plot = plot_time_series(enk, parameters = "x", intervals = c(0.1, 0.9))
  expect_equal(plot$data$Mean, summarise_output(enk, target = 3)$Mean)
  lv = plot_time_series(as.data.frame(lv_output), parameters = c("X", "Y"), intervals = c(0.025, 0.975))
  expect_equal(nrow(lv$data), length(unique(paste(lv_output$ParameterName, lv_output$Dimension))))
})

test_that("plot_filter plots the weighted mean and quantiles at each target, one panel per dimension", {
  output = as.data.frame(sir_cwna_model)
  plot = plot_filter(output, parameters = "x")
  expect_s3_class(plot, "ggplot")
  summary = summarise_output(output, probs = c(0.05, 0.95))
  expect_equal(plot$data$Mean, summary$Mean)
  expect_equal(plot$data$Lower, summary$Q5)
  expect_equal(plot$data$Upper, summary$Q95)
  expect_equal(levels(plot$data$Panel), c("x[1]", "x[2]"))
  one = plot_filter(output, parameters = "x", dimensions = 2, intervals = NULL)
  expect_equal(one$data$Mean, summary$Mean[summary$Dimension == 2])
  expect_false("Lower" %in% names(one$data))
  expect_error(plot_filter(output, parameters = "x", dimensions = 5), "None of the requested dimensions")
  expect_error(plot_filter(output, parameters = "x", intervals = c(0.9, 0.1)), "intervals must be")
  expect_error(plot_filter(output, parameters = "nope"), "not found in output")
})

test_that("plot_filter works on EnK output", {
  enk = enk_like_output(members = 20, targets = 3)
  plot = plot_filter(enk, parameters = "x")
  expect_equal(plot$data$Target, rep(1:3, each = 2))
  expect_equal(plot$data$Mean, summarise_output(enk)$Mean)
  expect_equal(plot$data$ESS, rep(20, 6))
})

test_that("plot_time_series without intervals still draws one line per point", {
  output = as.data.frame(sir_cwna_model)
  plot = plot_time_series(output, parameters = "x", target = 3)
  expect_true(inherits(plot$layers[[1]]$geom, "GeomLine"))
  expect_equal(length(plot$layers), 1)
  expect_equal(nrow(plot$data), sum(output$Target == 3))
})
