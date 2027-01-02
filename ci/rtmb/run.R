# Run from ioverse, with the other package checkouts in the same parent directory.
suite <- normalizePath("ci/rtmb", mustWork = TRUE)
setwd("..")
for (pkg in c("antitrust", "coordination", "vertical", "financial", "RTMB")) {
  message(pkg, " ", packageVersion(pkg), " at ", find.package(pkg))
}
stopifnot(packageVersion("antitrust") >= "1.0.1.9043")
stopifnot(packageVersion("financial") >= "0.2.0.9025")
scripts <- list.files(suite, pattern = "[.]R$", full.names = TRUE)
scripts <- scripts[basename(scripts) != "run.R"]
for (script in scripts) {
  message("Running ", basename(script))
  status <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(script)))
  if (status != 0L) stop("Failed ", basename(script))
}
message(length(scripts), " derivative checks completed")
