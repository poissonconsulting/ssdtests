test_that("ssd_hc passing all boots ccme_chloride lnorm_lnorm", {
  fits <- ssd_fit_dists(
    ssddata::ccme_chloride,
    min_pmix = 0.0001,
    at_boundary_ok = TRUE,
    dists = c("lnorm_lnorm", "llogis_llogis")
  )
  skip_on_os(c("linux", "windows"))
  withr::with_seed(102, {
    hc <- ssd_hc(fits, ci = TRUE, nboot = 1000, average = FALSE)
  })
  expect_s3_class(hc, "tbl_df")
  expect_snapshot_boot_data(hc, "hc_cis_chloride50")
})


test_that("ssd_hc cis with error and multiple dists", {
  withr::with_seed(99, {
    conc <- ssd_rlnorm_lnorm(
      30,
      meanlog1 = 0,
      meanlog2 = 1,
      sdlog1 = 1 / 10,
      sdlog2 = 1 / 10,
      pmix = 0.2
    )
  })
  data <- data.frame(Conc = conc)
  fit <- ssd_fit_dists(
    data,
    dists = c("lnorm", "llogis_llogis"),
    min_pmix = 0.1
  )
  expect_identical(attr(fit, "min_pmix"), 0.1)
  skip_on_os(c("linux", "windows"))
  withr::with_seed(99, {
    hc_err_two <- ssd_hc(
      fit,
      ci = TRUE,
      nboot = 100,
      average = FALSE,
      delta = 100
    )
  })
  expect_snapshot_boot_data(hc_err_two, "hc_err_two")
  withr::with_seed(99, {
    hc_err_avg <- ssd_hc(
      fit,
      ci = TRUE,
      nboot = 100,
      delta = 100,
      ci_method = "MACL"
    )
  })
  expect_snapshot_boot_data(hc_err_avg, "hc_err_avg2")
})


test_that("ssd_hc calculates cis in parallel but one distribution", {
  local_multisession()
  data <- ssddata::ccme_boron
  fits <- ssd_fit_dists(data, dists = "lnorm")
  withr::with_seed(10, {
    hc <- ssd_hc(
      fits,
      ci = TRUE,
      nboot = 10,
      ci_method = "MACL",
      samples = TRUE
    )
  })
  expect_snapshot_data(hc, "hcici_multi")
})

test_that("ssd_hc calculates cis in parallel with two distributions", {
  local_multisession()
  data <- ssddata::ccme_boron
  fits <- ssd_fit_dists(data, dists = c("lnorm", "llogis"))
  withr::with_seed(10, {
    hc <- ssd_hc(fits, ci = TRUE, nboot = 10, ci_method = "MACL")
  })
  expect_snapshot_value(hc$se, style = "deparse")
})

test_that("ssd_hc identical if in parallel", {
  data <- ssddata::ccme_boron
  fits <- ssd_fit_dists(data, dists = c("lnorm", "llogis"))
  withr::with_seed(10, {
    hc <- ssd_hc(fits, ci = TRUE, nboot = 10)
  })
  local_multisession(workers = 2)
  withr::with_seed(10, {
    hc2 <- ssd_hc(fits, ci = TRUE, nboot = 10)
  })
  expect_equal(hc, hc2)
})

test_that("hc est_method and ci_method combos", {
  fit1 <- ssd_fit_dists(ssddata::ccme_boron, dists = "lnorm")
  fit2 <- ssd_fit_dists(ssddata::ccme_boron, dists = c("lnorm", "llogis"))
  fits <- list(fit1, fit2)

  est_methods <- ssd_est_methods()
  ci_methods <- ssd_ci_methods()
  parametric <- c(TRUE, FALSE)
  ci <- c(FALSE, TRUE)
  average <- c(TRUE, FALSE)

  data <- tidyr::expand_grid(
    fit = fits,
    average = average,
    est_method = est_methods,
    ci = ci,
    parametric = parametric,
    ci_method = ci_methods
  )
  data$seed <- 10
  data$id <- seq_len(nrow(data))

  func <- function(
    fit,
    average,
    est_method,
    ci_method,
    parametric,
    ci,
    seed,
    id
  ) {
    withr::with_seed(seed, {
      hc <- ssd_hc(
        fit,
        average = average,
        est_method = est_method,
        ci_method = ci_method,
        parametric = parametric,
        ci = ci,
        nboot = 10
      )
    })
    expect_s3_class(hc, "tbl")
    hc$id <- id
    hc
  }
  ls <- purrr::pmap(data, .f = func)

  ls <- dplyr::bind_rows(ls)
  data <- dplyr::rename(
    data,
    ci_method_arg = "ci_method",
    est_method_arg = "est_method"
  )
  data <- dplyr::inner_join(data, ls, by = "id")
  data$fit <- NULL
  expect_snapshot_data(data, "all_hc_combos")
})

test_that("hc multi_ci lnorm default 100", {
  fits <- ssd_fit_dists(ssddata::ccme_boron)
  withr::with_seed(102, {
    hc_average <- ssd_hc(
      fits,
      average = TRUE,
      ci = TRUE,
      nboot = 100,
      ci_method = "MACL",
      est_method = "arithmetic",
      samples = TRUE
    )
  })
  withr::with_seed(102, {
    hc_multi <- ssd_hc(
      fits,
      average = TRUE,
      ci_method = "multi_free",
      ci = TRUE,
      nboot = 100,
      min_pboot = 0.8,
      samples = TRUE
    )
  })

  testthat::expect_snapshot({
    hc_average
  })
  testthat::expect_snapshot({
    hc_multi
  })
})

test_that("ssd_hc cis with error", {
  skip_on_os("linux")

  withr::with_seed(99, {
    conc <- ssd_rlnorm_lnorm(
      30,
      meanlog1 = 0,
      meanlog2 = 1,
      sdlog1 = 1 / 10,
      sdlog2 = 1 / 10,
      pmix = 0.2
    )
    data <- data.frame(Conc = conc)
    fit <- ssd_fit_dists(data, dists = "lnorm_lnorm", min_pmix = 0.1)
    expect_identical(attr(fit, "min_pmix"), 0.1)
    expect_warning(
      hc_err_na <- ssd_hc(
        fit,
        ci = TRUE,
        ci_method = "multi_fixed",
        min_pboot = 0.99,
        nboot = 100
      )
    )
    hc_err <- ssd_hc(
      fit,
      ci = TRUE,
      nboot = 100,
      min_pboot = 0.92,
      ci_method = "weighted_samples"
    )
  })
  expect_s3_class(hc_err_na, "tbl")
  expect_snapshot_data(hc_err_na, "hc_err_na")
  expect_s3_class(hc_err, "tbl")
  expect_snapshot_data(hc_err, "hc_err")
})

test_that("ssd_hc comparable parametric and non-parametric big sample size", {
  withr::with_seed(99, {
    data <- data.frame(Conc = ssd_rlnorm(10000, 2, 1))
    fit <- ssd_fit_dists(data, dists = "lnorm")
  })
  withr::with_seed(10, {
    hc_para <- ssd_hc(
      fit,
      ci = TRUE,
      nboot = 10,
      ci_method = "MACL",
      samples = TRUE
    )
  })
  expect_snapshot_data(hc_para, "hc_para")
  withr::with_seed(10, {
    hc_nonpara <- ssd_hc(
      fit,
      ci = TRUE,
      nboot = 10,
      parametric = FALSE,
      ci_method = "MACL",
      samples = TRUE
    )
  })
  expect_snapshot_data(hc_nonpara, "hc_nonpara")
})

test_that("not all estimates if fail", {
  dir <- withr::local_tempdir()

  fit <- ssd_fit_dists(ssddata::ccme_boron, dists = c("lnorm", "lnorm_lnorm"))
  withr::with_seed(49, {
    hc <- ssd_hc(
      fit,
      nboot = 10,
      ci = TRUE,
      ci_method = "multi_fixed",
      parametric = TRUE,
      save_to = dir,
      min_pboot = 0.8,
      samples = TRUE
    )
  })
  expect_snapshot_data(hc, "hc_notallestimates")
  expect_identical(
    list.files(dir),
    c(
      "data_000000000_multi.csv",
      "data_000000001_multi.csv",
      "data_000000002_multi.csv",
      "data_000000003_multi.csv",
      "data_000000004_multi.csv",
      "data_000000005_multi.csv",
      "data_000000006_multi.csv",
      "data_000000007_multi.csv",
      "data_000000008_multi.csv",
      "data_000000009_multi.csv",
      "data_000000010_multi.csv",
      "estimates_000000000_multi.rds",
      "estimates_000000001_multi.rds",
      "estimates_000000002_multi.rds",
      "estimates_000000003_multi.rds",
      "estimates_000000004_multi.rds",
      "estimates_000000005_multi.rds",
      "estimates_000000006_multi.rds",
      "estimates_000000007_multi.rds",
      "estimates_000000008_multi.rds",
      "estimates_000000009_multi.rds",
      "estimates_000000010_multi.rds"
    )
  )
})

test_that("ssd_hc cis may not bracket estimate", {
  fits <- ssd_fit_dists(ssddata::ccme_boron)
  withr::local_seed(4)
  hc <- ssd_hc(fits, ci = TRUE, nboot = 2)
  expect_true(all(hc$lcl > hc$est))
})

test_that("ssd_plot cis boron 2 bootstraps", {
  fits <- ssd_fit_dists(ssddata::ccme_boron)
  withr::local_seed(4)
  pred <- predict(fits, ci = TRUE, nboot = 2)
  expect_snapshot_plot(
    ssd_plot(ssddata::ccme_boron, pred),
    "boron_pred_ci_nboot5"
  )
})

test_that("ssd_hc and ssd_hp identical if in parallel for all ci methods", {
  fits <- ssd_fit_dists(ssddata::ccme_boron)

  run <- function(ci_method) {
    withr::with_seed(10, {
      hc <- ssd_hc(fits, ci = TRUE, nboot = 100, ci_method = ci_method)
    })
    withr::with_seed(10, {
      hp <- ssd_hp(
        fits,
        conc = 1,
        ci = TRUE,
        nboot = 100,
        ci_method = ci_method,
        proportion = TRUE
      )
    })
    list(hc = hc, hp = hp)
  }

  sequential <- lapply(ssd_ci_methods(), run)
  local_multisession(workers = 2)
  parallel <- lapply(ssd_ci_methods(), run)

  expect_identical(parallel, sequential)
  for (x in sequential) {
    expect_true(all(x$hc$pboot >= 0.9))
    expect_true(all(x$hc$lcl < x$hc$est & x$hc$est < x$hc$ucl))
    expect_true(all(x$hp$lcl < x$hp$est & x$hp$est < x$hp$ucl))
  }
})
