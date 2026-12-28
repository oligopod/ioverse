# Each exhibit runs in a fresh R session from the ioverse root.
check_case <- function(results, name, tolerance = 1e-5) {
  path <- file.path("experiments", "case-replication", paste0(name, ".csv"))
  stopifnot(is.data.frame(results), nrow(results) > 0, !anyDuplicated(names(results)))
  numbers <- names(results)[vapply(results, is.numeric, logical(1))]
  stopifnot(length(numbers) > 0L, is.numeric(tolerance), length(tolerance) > 0L,
            all(is.finite(tolerance)), all(tolerance >= 0))
  if (length(tolerance) == 1L) tolerance <- setNames(rep(tolerance, length(numbers)), numbers)
  stopifnot(setequal(names(tolerance), numbers))
  validate <- function(x) {
    stopifnot(!anyNA(x), all(vapply(x[numbers], function(v) all(is.finite(v)), logical(1))))
  }
  validate(results)
  args <- commandArgs(trailingOnly = TRUE)
  if (identical(args, "--write")) {
    write.csv(results, path, row.names = FALSE)
    message("Wrote ", path)
    return(invisible(results))
  }
  if (length(args)) stop("Use no arguments to verify or --write to update")
  expected <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  stopifnot(identical(names(results), names(expected)), nrow(results) == nrow(expected))
  validate(expected)
  for (key in names(results)) {
    x <- results[[key]]
    y <- expected[[key]]
    bad <- if (key %in% numbers) abs(x - y) > tolerance[[key]] else as.character(x) != as.character(y)
    if (any(bad)) stop(name, " mismatch in ", key, " at row ", which(bad)[1])
  }
  message(name, " verified ", nrow(results), " rows")
  invisible(results)
}
