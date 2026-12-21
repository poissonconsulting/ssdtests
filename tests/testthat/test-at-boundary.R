test_that("fitted parameters are exactly on a bound or well clear of it for all curated ssddata datasets", {
  datasets <- suppressMessages(ssddata::ssd_data_sets())

  # relative distance of each bounded parameter from each of its finite bounds
  bound_distances <- function(fits) {
    data <- ssdtools:::.data_fitdists(fits)
    distances <- lapply(fits, function(fit) {
      dist <- ssdtools:::.dist_tmbfit(fit)
      if (!ssdtools:::is_bounds(dist)) {
        return(NULL)
      }
      bounds <- ssdtools:::bdist(
        dist,
        data,
        attr(fits, "min_pmix"),
        attr(fits, "range_shape1"),
        attr(fits, "range_shape2")
      )
      pars <- unlist(ssdtools:::.pars_tmbfit(fit))
      distances <- lapply(c("lower", "upper"), function(side) {
        bound <- as.numeric(bounds[[side]][names(pars)])
        finite <- is.finite(bound)
        tibble::tibble(
          dist = dist,
          par = names(pars)[finite],
          side = side,
          distance = abs(pars[finite] - bound[finite]) /
            pmax(1, abs(bound[finite]))
        )
      })
      dplyr::bind_rows(distances)
    })
    dplyr::bind_rows(distances)
  }

  distances <- lapply(names(datasets), function(name) {
    distances <- lapply(c(FALSE, TRUE), function(rescale) {
      fits <- ssd_fit_dists(
        datasets[[name]],
        dists = ssd_dists_all(),
        rescale = rescale,
        computable = FALSE,
        at_boundary_ok = TRUE,
        silent = TRUE
      )
      distances <- bound_distances(fits)

      at_bound <- tapply(distances$distance == 0, distances$dist, any)
      expect_identical(
        ssd_at_boundary(fits)[names(at_bound)],
        at_bound[names(at_bound)] |> c()
      )

      distances$rescale <- rescale
      distances
    })
    distances <- dplyr::bind_rows(distances)
    distances$dataset <- name
    distances
  })
  distances <- dplyr::bind_rows(distances)

  expect_gt(sum(distances$distance == 0), 100)
  expect_gt(min(distances$distance[distances$distance > 0]), 1e-06)

  at_bound <- distances[distances$distance == 0, ]
  at_bound <- at_bound[c("dataset", "rescale", "dist", "par", "side")]
  expect_snapshot_data(at_bound, "at_bound")
})
