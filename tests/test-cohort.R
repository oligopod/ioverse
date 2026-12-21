# Fail if an installer minimum is stale relative to a sibling package dependency.
source("tools/install_ioverse.R")
plan <- ioverse_install_plan()
root <- normalizePath(commandArgs(TRUE)[1L], mustWork = TRUE)
stopifnot(nrow(plan) == 7L, !anyDuplicated(plan$Package))
for (pkg in plan$Package) {
  d <- read.dcf(file.path(root, pkg, "DESCRIPTION"))
  stopifnot(d[1, "Package"] == pkg,
            compareVersion(d[1, "Version"], .iovrse_packages[[pkg]]$version) >= 0L)
  fields <- intersect(c("Depends", "Imports", "LinkingTo"), colnames(d))
  deps <- trimws(unlist(strsplit(d[1, fields], ",")))
  for (dep in deps) {
    name <- sub("[[:space:](].*$", "", dep)
    if (!name %in% plan$Package) next
    stopifnot(name %in% .iovrse_packages[[pkg]]$deps)
    if (grepl(">=", dep, fixed = TRUE)) {
      required <- trimws(sub("[)].*$", "", sub(".*>=", "", dep)))
      stopifnot(compareVersion(.iovrse_packages[[name]]$version, required) >= 0L)
    }
  }
}
cat("All seven source versions and dependency minima agree with the installer.\n")
