# Exercise real installation and namespace loading with an offline R repository.
local({
  installer <- new.env(parent = globalenv())
  script <- Sys.getenv("IOVERSE_INSTALLER", Sys.getenv("IOVRSE_INSTALLER", "tools/install_ioverse.R"))
  source(script, local = installer)
  fixture <- tempfile("ioverse-local-")
  dir.create(fixture)
  libraries <- .libPaths()
  options_before <- options(pkgType = "source")
  on.exit({
    for (pkg in c("antitrustBayes", "cmdstanr", "posterior")) {
      if (isNamespaceLoaded(pkg)) unloadNamespace(pkg)
    }
    .libPaths(libraries)
    options(options_before)
    unlink(fixture, recursive = TRUE)
  })
  visible <- file.path(fixture, "visible")
  target <- file.path(fixture, "target")
  sources <- file.path(fixture, "sources")
  repo <- file.path(fixture, "repo")
  contrib <- file.path(repo, "src", "contrib")
  for (path in c(visible, sources, contrib)) dir.create(path, recursive = TRUE)
  .libPaths(visible, include.site = FALSE)
  repo_url <- paste0("file://", normalizePath(repo, winslash = "/"))

  write_package <- function(pkg, version, code, namespace, imports = NULL) {
    path <- file.path(sources, pkg)
    dir.create(file.path(path, "R"), recursive = TRUE, showWarnings = FALSE)
    writeLines(c(paste("Package:", pkg), paste("Version:", version),
      "Title: Installer Test Fixture", "Description: Minimal package for offline installer tests.",
      "Author: ioverse test suite", "Maintainer: ioverse test suite <testing@example.org>",
      "License: GPL-3", imports), file.path(path, "DESCRIPTION"))
    writeLines(namespace, file.path(path, "NAMESPACE"))
    writeLines(code, file.path(path, "R", "fixture.R"))
    path
  }
  write_external <- function(pkg, version) {
    write_package(pkg, version, sprintf('%s_version <- function() "%s"', pkg, version),
                  sprintf("export(%s_version)", pkg))
  }
  pack <- function(pkg, version) {
    archive <- file.path(contrib, paste0(pkg, "_", version, ".tar.gz"))
    cwd <- setwd(sources)
    on.exit(setwd(cwd))
    utils::tar(archive, files = pkg, compression = "gzip", tar = "internal")
  }

  # Scope the cohort fixture to the two imports whose minimum versions matter.
  old <- c(cmdstanr = "0.9.0", posterior = "1.7.0")
  current <- c(cmdstanr = "1.0.0", posterior = "1.8.0")
  spec <- installer$.iovrse_packages$antitrustBayes
  spec$deps <- character()
  spec$cran <- spec$cran[names(current)]
  installer$.iovrse_packages <- list(antitrustBayes = spec)
  write_package("antitrustBayes", spec$version,
    "dependency_versions <- function() c(cmdstanr = cmdstanr_version(), posterior = posterior_version())",
    c("export(dependency_versions)", "importFrom(cmdstanr, cmdstanr_version)",
      "importFrom(posterior, posterior_version)"),
    "Imports: cmdstanr (>= 1.0.0), posterior (>= 1.8.0)")
  for (pkg in names(old)) {
    stale <- write_external(pkg, old[[pkg]])
    installer$.iovrse_install_source(stale, visible, quiet = TRUE, build_vignettes = FALSE)
    write_external(pkg, current[[pkg]])
    pack(pkg, current[[pkg]])
  }
  tools::write_PACKAGES(contrib, type = "source")
  install <- function() installer$install_ioverse("antitrustBayes", lib = target,
    source_root = sources, repos = repo_url, quiet = TRUE, build_vignettes = FALSE)

  for (pkg in names(old)) {
    loadNamespace(pkg, lib.loc = visible)
    stopifnot(as.character(getNamespaceVersion(pkg)) == old[[pkg]])
    error <- tryCatch(install(), error = identity)
    if (!inherits(error, "error")) stop("Installer accepted stale loaded ", pkg, call. = FALSE)
    expected <- paste0("Restart R before installing or selecting a different loaded package: ", pkg, ".")
    if (!startsWith(conditionMessage(error), expected))
      stop("Unexpected error for stale loaded ", pkg, ": ", conditionMessage(error), call. = FALSE)
    stopifnot(!dir.exists(target))
    unloadNamespace(pkg)
  }

  plan <- install()
  stopifnot(identical(plan$Action, "keep"),
    identical(antitrustBayes::dependency_versions(), current))
  for (pkg in c(names(current), "antitrustBayes")) {
    path <- getNamespaceInfo(asNamespace(pkg), "path")
    stopifnot(identical(normalizePath(path), normalizePath(file.path(target, pkg))))
  }
  cat("Offline installer rejected stale loaded dependencies and installed compatible namespaces.\n")
})
