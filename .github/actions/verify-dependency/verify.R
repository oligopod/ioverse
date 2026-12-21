# Run after installation, in a new R process using the same library as the tests.
verify_dependency <- function(pkg, description, checkout, sha, exports = "") {
  if (!grepl("^[0-9a-fA-F]{40}$", sha)) stop("Expected a full Git SHA")
  head <- system2("git", c("-C", shQuote(checkout), "rev-parse", "HEAD"), stdout = TRUE)
  if (!identical(head, tolower(sha))) stop("Wrong checkout SHA for ", pkg)
  source <- read.dcf(file.path(checkout, "DESCRIPTION"))
  if (source[1, "Package"] != pkg) stop("Wrong source package")
  d <- read.dcf(description)
  fields <- intersect(c("Depends", "Imports", "Suggests", "LinkingTo"), colnames(d))
  deps <- trimws(unlist(strsplit(d[1, fields], ",")))
  dep <- deps[sub("[[:space:](].*$", "", deps) == pkg]
  if (length(dep) != 1L) stop("Expected one declared dependency on ", pkg)
  version <- source[1, "Version"]
  if (grepl("(", dep, fixed = TRUE)) {
    bound <- trimws(sub("[)].*$", "", sub(".*[(]", "", dep)))
    op <- sub("[^<>=].*$", "", bound)
    if (!op %in% c(">", ">=", "==", "<", "<=")) stop("Unsupported requirement ", dep)
    minimum <- trimws(sub("^[<>=]+", "", bound))
    if (!do.call(op, list(package_version(version), package_version(minimum))))
      stop("Source version violates ", dep)
  }
  ns <- loadNamespace(pkg)
  path <- getNamespaceInfo(ns, "path")
  loaded <- as.character(getNamespaceVersion(ns))
  if (loaded != version) stop("Installed version mismatch for ", pkg, " at ", path)
  required <- trimws(strsplit(exports, ",", fixed = TRUE)[[1]])
  missing <- setdiff(required[nzchar(required)], getNamespaceExports(ns))
  if (length(missing)) stop("Missing exports: ", paste(missing, collapse = ", "))
  cat(pkg, loaded, head, normalizePath(path), "\n")
  invisible(TRUE)
}
if (!sys.nframe()) do.call(verify_dependency, as.list(commandArgs(TRUE)))
