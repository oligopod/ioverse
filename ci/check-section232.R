# From the ioverse root, run Rscript --vanilla ci/check-section232.R.
# The CSV is a transcription of the separate tariff results in USITC
# Publication 5405, Tables F.9 and F.10. It is never a calibration input.
local({
  if (!requireNamespace("vertical", quietly = TRUE) ||
      packageVersion("vertical") < "0.3.1.9038")
    stop("Install vertical >= 0.3.1.9038 for the Section 232 example")
  if (!requireNamespace("trade", quietly = TRUE) ||
      packageVersion("trade") < "0.9.1.9013")
    stop("Install trade >= 0.9.1.9013 for the Section 232 industry data")
  source(system.file("examples", "section232.R", package = "vertical",
                     mustWork = TRUE), local = TRUE)
  years <- 2018:2021
  industries <- trade::section232Industries
  stopifnot(nrow(industries) == 132L, all(table(industries$Year) == 33L),
            setequal(industries$Year, years))
  metals <- c("Steel", "Aluminum")
  run <- function(year, metal) {
    r <- if (metal == "Steel") section232_network(year, steel = 0) else
      section232_network(year, aluminum = 0)
    x <- r[r$metal == metal, ]
    stopifnot(nrow(x) == 3L, !anyDuplicated(x$source))
    x <- x[match(c("Domestic", "Covered", "Uncovered"), x$source), ]
    stopifnot(!anyNA(x), all(x$quantity > 0), all(x$buyer > 0),
              abs(sum(x$initial_share * x$quantity * x$buyer) -
                  x$spending[1]) < 1e-9)
    # Simulations remove a duty. USITC expresses the duty's effect relative
    # to removal, so invert the ratios rather than negating the changes.
    100 * (1 / c(x$seller[1:2], x$buyer[2], x$seller[3], x$quantity) - 1)
  }
  calculated <- vapply(years, function(y)
    c(run(y, "Steel"), run(y, "Aluminum")), numeric(14))
  reference <- read.csv("experiments/case-replication/section232.csv",
                        check.names = FALSE, stringsAsFactors = FALSE)
  stopifnot(identical(names(reference), c("metal", "source", "measure", as.character(years))),
            identical(reference$metal, rep(metals, each = 7)),
            identical(reference$source, rep(c("Domestic", "Covered", "Covered", "Uncovered",
                                               "Domestic", "Covered", "Uncovered"), 2)),
            identical(reference$measure, rep(c("seller","seller","buyer","seller",
                                                "quantity","quantity","quantity"), 2)))
  targets <- as.matrix(reference[as.character(years)])
  stopifnot(all(is.finite(targets)), all(is.finite(calculated)))
  # Check the two series shared with the trade data independently of the solver.
  inputs <- trade::section232
  idx <- match(metals, inputs$metal)
  stopifnot(identical(inputs$domesticPriceEffect[idx], targets[c(1,8), 1]),
            identical(inputs$coveredQuantityEffect[idx], targets[c(6,13), 1]))
  gap <- abs(calculated - targets)
  limit <- matrix(.005, 14, 4)
  # Only 2018 covered steel quantity crosses the half-unit rounding boundary.
  # Reconstructed -23.6749932 vs published -23.68, in percentage points.
  limit[6, 1] <- .00501
  bad <- which(gap > limit, arr.ind = TRUE)
  if (nrow(bad)) {
    i <- bad[1, 1]
    j <- bad[1, 2]
    stop(sprintf("%s %d %s %s: %.8f vs published %.2f",
                 reference$metal[i], years[j], reference$source[i],
                 reference$measure[i], calculated[i,j], targets[i,j]))
  }
  message(sprintf("Section 232 verified %d results. Largest gap %.8f percentage points.",
                  length(gap), max(gap)))
})
