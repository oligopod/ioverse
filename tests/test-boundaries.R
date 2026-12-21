# Check all sibling source trees, including files absent from installed packages.
source("tools/install_ioverse.R")
root <- normalizePath(commandArgs(TRUE)[1L], mustWork = TRUE)
packages <- ioverse_install_plan()$Package
inspect <- function(expr, file, app) {
  if (!is.call(expr) && !is.expression(expr) && !is.pairlist(expr)) return()
  if (is.call(expr) && is.symbol(expr[[1]])) {
    op <- as.character(expr[[1]])
    if (op %in% c("::", ":::")) {
      target <- as.character(expr[[2]])
      if (op == ":::" && target %in% packages) stop("Private ecosystem API in ", file)
      if (!app && target %in% c("shiny", "rhandsontable")) stop("GUI call in ", file)
    }
  }
  for (i in seq_along(expr)) inspect(expr[[i]], file, app)
}
for (pkg in packages) {
  path <- file.path(root, pkg)
  app <- pkg == "competitiontoolbox"
  d <- read.dcf(file.path(path, "DESCRIPTION"))
  fields <- intersect(c("Depends", "Imports", "LinkingTo", "Suggests"), colnames(d))
  deps <- sub("[[:space:](].*$", "", trimws(unlist(strsplit(d[1, fields], ","))))
  forbidden <- c("ioverse", if (!app) c("shiny", "rhandsontable", "competitiontoolbox"),
                 if (pkg == "antitrust") setdiff(packages, pkg))
  bad <- intersect(deps, forbidden)
  if (length(bad)) stop(pkg, " has disallowed dependencies: ", paste(bad, collapse = ", "))
  dirs <- list.dirs(file.path(path, "inst"), full.names = FALSE)
  if (!app && any(grepl("(^|/)[^/]*shiny($|/)", dirs, ignore.case = TRUE)))
    stop("Bundled GUI in ", pkg)
  files <- list.files(file.path(path, "R"), pattern = "[.][rR]$", full.names = TRUE)
  stopifnot(length(files) > 0L)
  for (file in files) inspect(parse(file, keep.source = FALSE), file, app)
  cat(pkg, length(files), "R files passed dependency checks\n")
}
