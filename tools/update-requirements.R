# Generate the self-contained installer table from seven sibling DESCRIPTION files.
# Run at the repository root. --check compares without writing.
args <- commandArgs(TRUE)
root <- normalizePath(args[1], mustWork = TRUE)
file <- "tools/install_ioverse.R"
source(file)
pkgs <- names(.iovrse_packages)
base <- rownames(installed.packages(priority = "base"))
quoted <- function(x) encodeString(x, quote = '"')
entry <- function(pkg) {
  d <- read.dcf(file.path(root, pkg, "DESCRIPTION"))
  stopifnot(d[1, "Package"] == pkg, compareVersion(d[1, "Version"], .iovrse_packages[[pkg]]$version) >= 0)
  fields <- intersect(c("Depends", "Imports", "LinkingTo"), colnames(d))
  specs <- trimws(unlist(strsplit(d[1, fields], ",")))
  if (!all(grepl("^[A-Za-z][A-Za-z0-9.]*([[:space:]]*[(]>= *[0-9.-]+[)])?$", specs)))
    stop("Review unsupported dependency bounds in ", pkg)
  names(specs) <- sub("[[:space:](].*$", "", specs)
  internal <- intersect(names(specs), pkgs)
  external <- setdiff(names(specs), c("R", base, pkgs))
  bounds <- ifelse(grepl(">=", specs), sub(".*>= *([0-9.-]+).*", "\\1", specs), "0")
  names(bounds) <- names(specs)
  stopifnot(!anyNA(bounds[external]))
  deps <- if (!length(internal)) "character()" else if (length(internal) == 1L) quoted(internal) else
    paste0("c(", paste(quoted(internal), collapse = ", "), ")")
  cran <- if (!length(external)) "character()" else
    paste0("c(", paste(external, quoted(bounds[external]), sep = " = ", collapse = ", "), ")")
  sprintf("  %s = list(ref = %s, version = %s, deps = %s,\n    cran = %s)",
          pkg, quoted(.iovrse_packages[[pkg]]$ref), quoted(d[1, "Version"]), deps, cran)
}
lines <- readLines(file)
start <- which(lines == ".iovrse_packages <- list(")
end <- which(startsWith(lines, ".iovrse_order <-"))
stopifnot(length(start) == 1L, length(end) == 1L)
entries <- paste0(paste(vapply(pkgs, entry, character(1)), collapse = ",\n"), ")")
updated <- c(lines[seq_len(start)], strsplit(entries, "\n")[[1]], "", lines[end:length(lines)])
invisible(parse(text = updated))
if ("--check" %in% args) {
  if (!identical(lines, updated)) stop("Regenerate installer requirements with tools/update-requirements.R")
} else writeLines(updated, file)
