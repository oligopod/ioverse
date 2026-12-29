# Update the self-contained installer from seven sibling DESCRIPTION files.
# Run at the repository root. --check compares without writing.
update_requirements <- function(root, check = FALSE, file = "tools/install_ioverse.R") {
  root <- normalizePath(root, mustWork = TRUE)
  source(file, local = TRUE)
  pkgs <- names(.iovrse_packages)
  base <- rownames(installed.packages(priority = "base"))
  quoted <- function(x) encodeString(x, quote = '"')
  descriptions <- setNames(lapply(pkgs, function(pkg) {
    d <- read.dcf(file.path(root, pkg, "DESCRIPTION"))
    stopifnot(d[1, "Package"] == pkg)
    fields <- intersect(c("Depends", "Imports", "LinkingTo"), colnames(d))
    specs <- trimws(unlist(strsplit(d[1, fields], ",")))
    if (!all(grepl("^[A-Za-z][A-Za-z0-9.]*([[:space:]]*[(]>= *[0-9.-]+[)])?$", specs)))
      stop("Review unsupported dependency bounds in ", pkg, call. = FALSE)
    deps <- sub("[[:space:](].*$", "", specs)
    bounds <- character()
    for (i in seq_along(specs)) {
      dep <- deps[[i]]
      minimum <- if (grepl(">=", specs[[i]], fixed = TRUE))
        sub(".*>= *([0-9.-]+).*", "\\1", specs[[i]]) else "0"
      if (!dep %in% names(bounds) || utils::compareVersion(minimum, bounds[[dep]]) > 0L)
        bounds[[dep]] <- minimum
    }
    list(version = d[1, "Version"], dependencies = bounds)
  }), pkgs)

  # Preserve the existing compatibility floor unless a sibling requires more.
  minimums <- vapply(.iovrse_packages, `[[`, character(1), "version")
  for (description in descriptions) {
    bounds <- description$dependencies
    for (dep in intersect(names(bounds), pkgs)) {
      if (utils::compareVersion(bounds[[dep]], minimums[[dep]]) > 0L)
        minimums[[dep]] <- bounds[[dep]]
    }
  }
  entries <- vapply(pkgs, function(pkg) {
    description <- descriptions[[pkg]]
    minimum <- minimums[[pkg]]
    if (!.iovrse_satisfies(description$version, minimum))
      stop(pkg, " source version ", description$version, " is below the minimum ", minimum,
           call. = FALSE)
    bounds <- description$dependencies
    internal <- intersect(names(bounds), pkgs)
    external <- setdiff(names(bounds), c("R", base, pkgs))
    deps <- if (!length(internal)) "character()" else if (length(internal) == 1L) quoted(internal) else
      paste0("c(", paste(quoted(internal), collapse = ", "), ")")
    cran <- if (!length(external)) "character()" else
      paste0("c(", paste(external, quoted(bounds[external]), sep = " = ", collapse = ", "), ")")
    sprintf("  %s = list(ref = %s, version = %s, deps = %s,\n    cran = %s)",
            pkg, quoted(.iovrse_packages[[pkg]]$ref), quoted(minimum), deps, cran)
  }, character(1))

  lines <- readLines(file)
  start <- which(lines == ".iovrse_packages <- list(")
  end <- which(startsWith(lines, ".iovrse_order <-"))
  stopifnot(length(start) == 1L, length(end) == 1L)
  entries <- paste0(paste(entries, collapse = ",\n"), ")")
  updated <- c(lines[seq_len(start)], strsplit(entries, "\n")[[1]], "", lines[end:length(lines)])
  invisible(parse(text = updated))
  if (check) {
    if (!identical(lines, updated))
      stop("Regenerate installer requirements with tools/update-requirements.R", call. = FALSE)
  } else writeLines(updated, file)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  update_requirements(args[[1L]], check = "--check" %in% args)
}
