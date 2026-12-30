# Install and check the ioverse R packages

For development use, source the public helper and request the whole cohort or a
package plus its dependencies:

```r
source("https://raw.githubusercontent.com/oligopod/ioverse/main/tools/install_ioverse.R")
install_ioverse("competitiontoolbox")     # app and its four ioverse dependencies
# install_ioverse()                       # all seven packages
# install_ioverse(packages = "vertical") # supply networks, including igraph
```

The helper installs required R-package dependencies from public repositories,
then installs the maintained ioverse packages in dependency order. It preserves
already compatible versions and does not let historical `Remotes` pins
replace a newer core. It checks the actual minimum versions; an unavailable
compatible release is an error, never a reason to substitute an older core.
The installer builds HTML vignettes for new installations using Pandoc and
installs their R dependencies as needed. For a runtime-only install on a machine
without Pandoc, set `build_vignettes = FALSE`. An ordinary installation needs no
Git checkout, release SHA, Slurm account, personal research library or TeX.

CmdStanR's **R package** is included when antitrustBayes is selected. CmdStan
itself and a C++ toolchain are needed only for operations that compile or fit
Stan models. The helper does not download or build CmdStan. Follow the Bayesian
package's separate estimation setup before using those operations.

The installer requires antitrust 1.0.1.9033 or later for statutory duties in
`counterfactual(duty = ...)` and support for multiple `mktSize` values in
panel extensions. The Section 232 example uses the industry data in
trade 0.9.1.9013 and the network in vertical 0.3.1.9038. The installer
requires at least these versions when you select those packages.
If you install only vertical, add trade to run that example. If a reused
installation lacks local vignettes, the
[tariff guide](https://oligopod.github.io/trade/articles/Reference.html)
includes a worked steel duty reduction.

For financial, the minimum is 0.2.0.9014, the first version that runs
without the retired `cubature` dependency.

The installer requires antitrustBayes 0.3.0.9009 or later for seeded
simulations. Earlier versions forwarded `seed` to the deterministic solver.
With antitrust 1.0.1.9031 and antitrustBayes 0.3.0.9008, that caused every
draw in the seeded CI example to fail.

Use `lib = "path/to/your/R/library"` to select a writable library explicitly.
Run `ioverse_install_plan("competitiontoolbox")` for current minimum versions. Planning checks the installed
`calibrate_model()` export and method for each structural dependency without
loading it. It refreshes same-version builds missing this API. A newer
incompatible build requires a compatible library selection.
Compatible packages are kept. If they lack rendered guides, the installer
names those packages. To rebuild guides from compatible local source, use
`source_root` in a fresh R session. `ioverse_install_plan()` prints the current version plan without
installing anything or creating a library.

## Local development and CI

The remote recipe requires the compatible cohort and this helper to have been
published. Uncommitted local fixes are not available through public GitHub
URLs. Before publishing a coordinated change, validate its sibling checkouts:

```r
source("tools/install_ioverse.R")
install_ioverse(source_root = "path/to/parent/of/seven/checkouts",
               lib = "path/to/designated/development/library")
```

This optional route builds and installs a vignette-enabled bundle from each
supplied source. With `build_vignettes = FALSE` it installs directly from source.
It refreshes equal-version local sources so
development changes are actually exercised, and refuses to downgrade a newer
installed version. The ordinary remote path needs no sibling checkouts.

`tests/test-install-ioverse.R` checks dependency closure, protection against
recursive pinned downgrades and failure reporting. `tests/test-install-local.R`
installs small R packages from an offline repository in a temporary library. It
checks that the installer rejects stale loaded dependencies and upgrades stale
disk versions before loading the antitrustBayes fixture. `tests/test-verifier.R`
exercises the shared dependency verification action. `.ci/smoke_ioverse.R`
executes the documented deterministic examples using installed packages from
outside the checkout and constructs the GUI
without starting a browser/server. The weekly ordinary-use workflow installs the
complete source cohort in a clean Ubuntu library before running this smoke check.
See the [CI guide](../ci/README.md#github-actions) for triggers and local commands.

## Updating the installer

From the ioverse repository root, run
`Rscript --vanilla tools/update-requirements.R ..` with the seven package
checkouts as siblings. The generator updates the self-contained installer
from their DESCRIPTION files. It keeps compatible cohort minima across
development releases, raises them when a sibling requires a higher version,
and checks that each checkout meets its minimum. It includes required external
dependencies and their version bounds. Use `--check` after the directory argument
to verify the installer table without writing. The weekly ordinary-use workflow
checks the committed table against sibling source before installing it.

Each package’s `R tests` workflow calls
[`fast.yml@main`](https://github.com/oligopod/ioverse/blob/main/.github/workflows/fast.yml) for matching pushes to its
default branch, matching pull requests and manual dispatch. It tests the calling
package with dependencies for that job. The hub’s separate ordinary-use
workflow installs and tests the complete source cohort on Sundays and on
manual runs.

## Field studies

See [blinded submission and replay checks](field-review.md) for the offline R review workflow.
See the [40-session field study](../experiments/field-study/README.md) for the report, analysis and manual runner.
