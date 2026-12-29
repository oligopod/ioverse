# ioverse bug report, 2026-12-29

This file lists every defect found by a seven-agent review of the ioverse packages on 2026-12-29. It is written for an agent with the `gh` CLI, who will turn the entries into GitHub issues and pull requests. Nothing here has been fixed.

## Instructions for the receiving agent

1. **Validate before fixing.** Reproduce each entry against current source before changing code. If it does not reproduce, or the behaviour turns out to be intended, record the evidence on the issue and close or relabel it. Entries marked SUSPECTED, TRACED or RELAYED need this most.
2. **Follow the hub `AGENTS.md`.** Search existing issues first. Open each issue in the owning repository; put cross-package items in `oligopod/ioverse`. Fixes to equilibrium solvers, welfare calculations, estimation or shared APIs go on a short-lived branch with a pull request and an independent AI review. Routine fixes may go straight to the maintained branch. Record the resolving commit and checks on the issue.
3. **Add a permanent regression test for every confirmed bug**, checked against an independent identity, benchmark or hand calculation, not against the function's own output.
4. **One issue per entry** unless an entry says it shares a fix with another. Entry IDs (for example `AT-1`) are local to this file.

### Evidence labels

- **REPRODUCED**: the reviewing agent ran code and saw the failure.
- **TRACED**: read end to end in the source, not executed.
- **SUSPECTED**: inferred from the source, not confirmed.
- **RELAYED**: found and run by a helper agent; the reviewing agent did not re-run it.
- **LINES CHECKED**: the cited lines were re-read on 2026-12-29 while writing this file. This confirms the code is as described, not that the failure reproduces.

### Repositories and reviewed commits

| Package | GitHub remote | Branch | Commit | Version |
|---|---|---|---|---|
| antitrust | `luciu5/antitrust` | `master` | 30cb398 | 1.0.1.9028 |
| antitrustBayes | `luciu5/antitrustBayes` | `main` | d6e6390 | 0.3.0.9007 |
| trade | `luciu5/trade` | `master` | 977ce28 | 0.9.1.9007 |
| vertical | `oligopod/vertical` | `main` | b54987e | 0.3.1.9035 |
| coordination | `luciu5/coordination` | `main` | 2019fe0 | 0.1.1.9008 |
| financial | `luciu5/financial` | `main` | 71a37b0 | 0.2.0.9012 |
| iopolicy | `luciu5/iopolicy` | `main` | 83b45fd | 0.0.0.9000 |
| competitiontoolbox | `luciu5/competitiontoolbox` | `master` | 35570db | 0.9.1.9004 |
| ioverse (hub) | `oligopod/ioverse` | `main` | fbbb064 | n/a |

### Environment traps met during review

- The system-installed `antitrust` (0.99.43) and `trade` (0.8.8) are stale. Load sibling packages from source (`pkgload::load_all` or a scratch library). Several test failures seen during review came only from these stale installs.
- `antitrustBayes` does not load on the review host: it needs `cmdstanr >= 1.0.0` and `posterior >= 1.8.0`; 0.9.0.9002 and 1.7.0 are installed. Reviewers ran it from a scratch copy with those two floors relaxed. Do not commit a relaxed `DESCRIPTION`.
- No Stan compilation or sampling was run, per the hub rule on low-resource checks.
- `vertical`'s suite is already red on the review host (see `VE-6`).
- `antitrustBayes_clean_check/` beside the packages is a stale git worktree of `antitrustBayes` at v0.2.0 (detached HEAD 023617d). Ignore it. It can be removed with `git worktree remove`; a second prunable worktree is registered at `/scratch/m1cst00/mergerBayes/antitrustBayes_pin_1bcd7e2`.

### Suggested order

1. Wrong results with no warning: `AB-1`, `FI-1`, `TR-1` (with `AT-3`), `AT-1`, `AT-4` and `IP-1`, `CO-1`.
2. Silently ignored input: `AT-2`, `TR-2`, `VE-1`, `TR-3`, `VE-2`, `CT-1`, `IP-2`.
3. Crashes and misleading errors: `FI-2`, `FI-3`, `TR-4`, `TR-5`, `AT-5`, `AT-7`.
4. Tests, CI and installer: `VE-6`, `HUB-1` to `HUB-5`, `AB-4`.
5. The remainder, then documentation and vignettes.

Fix `antitrust` entries before `trade` ones: `trade` and `vertical` load `antitrust`, and `AT-2` may expose downstream calls that pass arguments which were previously swallowed.

---

## antitrust (`luciu5/antitrust`)

### AT-1. `calibrate()` ignores names on `prices`, `shares` and `margins`
- **Severity:** medium-high. **Evidence:** REPRODUCED.
- **Location:** `R/ModelArchitecture.R:282` (`calibrate`) and the legacy constructors.
- **What happens:** inputs are matched by position with no warning. The same data supplied as named, permuted vectors gave alpha = −1.760 against −1.805 with aligned input.
- **Expected:** when inputs are named, align them to `labels`, or stop on a mismatch.
- **Test:** permute named inputs and require the same calibration as the aligned call; mismatched names must error.

### AT-2. Unknown arguments are swallowed by `...` in `calibrate()` and `simulate()`
- **Severity:** medium. **Evidence:** REPRODUCED.
- **Location:** `R/ModelArchitecture.R:286,294,1448,1561`.
- **What happens:**
  - `calibrate(..., insidesize = 100, foo = 3)` returns without complaint and `insideSize` stays `NA`.
  - `simulate(fit, ownerPost, control.equ = list(maxit = 2))` and `simulate(..., bogus = 1)` give byte-identical results, so solver controls passed to `simulate()` are ignored.
- **Expected:** check dots against the constructor's formals and stop on unknown names. Either honour `control.equ` in `simulate()` or reject it.
- **Related:** `TR-2`, `VE-1` are the same defect downstream. Run downstream suites after this fix.

### AT-3. Quota-bound products keep their supplied margin after the policy
- **Severity:** high (through `trade`). **Evidence:** RELAYED; LINES CHECKED.
- **Location:** `R/MarginsMethods.R:476-484`, `calcMargins` for `LogitCap`: `margins <- object@margins # capacity-constrained margins not identified -- use supplied margins`.
- **What happens:** the post-policy margin of a capacity- or quota-bound product is the observed pre-policy margin. In the reproduction the report showed 0.300 where `(pricePost − mcPost)/pricePost` gives 0.379.
- **Note:** the comment shows the pre-policy behaviour is deliberate (the margin is not identified from a binding constraint). The defect is using it for the post-policy state, where price and marginal cost are both known. Decide whether the fix belongs here or in `trade`'s summary (`TR-1`).
- **Expected:** for constrained products post-policy, margin = `(pricePost − mcPost)/pricePost`.

### AT-4. `fake_market(seed = NULL)` returns the same market on every call
- **Severity:** high for Monte Carlo use. **Evidence:** REPRODUCED in `iopolicy` (`IP-1`); the `antitrust` copy has the same code, LINES CHECKED.
- **Location:** `R/SyntheticMarketDesign.R:35-47` (`.antitrust_market_begin_rng`).
- **What happens:** with `seed = NULL` the seed is drawn from the caller's RNG stream and the caller's RNG state is then restored. `set.seed(1); a <- fake_market(); b <- fake_market()` gives identical objects, so an unseeded loop produces N copies of one market.
- **Expected:** do not restore the RNG state when the seed was drawn from it.
- **Test:** two unseeded calls after one `set.seed()` must differ; two calls with the same explicit seed must match.

### AT-5. Results built without `insideSize` fail their own `validObject()`
- **Severity:** medium. **Evidence:** REPRODUCED; LINES CHECKED.
- **Location:** `R/BertrandRUMClasses.R:299-304`: `any(is.na(object@mktSize) | object@mktSize < 0)` stops with "mktSize must be a positive number".
- **What happens:** objects returned by `logit()`, `ces()` and `calibrate()` + `simulate()` without `insideSize` carry `mktSize = NA` and fail validity. `new("Subclass", obj)` therefore errors with a misleading message, which blocks subclassing.
- **Expected:** allow `NA` in the validity check, or set `mktSize` consistently.

### AT-6. Non-convergence is only a warning and is not stored on the result
- **Severity:** medium. **Evidence:** REPRODUCED (one run) and TRACED.
- **Location:** `R/PricesMethods.R:417-428`; the same fallback-then-warn block is repeated at `PricesMethods.R:418,613,729,911,1042` and `R/PriceDeltaMethods.R:206`. Calibration: about 28 `optim`/`optimize`/`constrOptim` calls in `R/ParamsMethods.R`, of which about 9 inspect `$convergence`; `:2457` takes `$par` directly.
- **What happens:** legacy `logit(..., control.equ = list(maxit = 2))` returns prices with FOC residual 6e-5 and one warning. Only the CES and Logit-Cournot branches recheck the residual. No convergence status is kept on the object.
- **Expected:** one shared solve helper that checks the residual and records convergence on the object or in `fit@diagnostics`; check `$convergence` after every calibration optimiser.

### AT-7. `checkEquilibrium()` reports AIDS and other classes as unsupported
- **Severity:** medium. **Evidence:** REPRODUCED.
- **Location:** `R/Equilibrium.R:7-24` (`.eq_class_family`).
- **What happens:** the class list is hard-coded, includes downstream `trade` class names, and is out of sync. Missing: `AIDS`, `PCAIDS`, `PCAIDSNests`, `Auction2ndCap`, and `trade`'s `TariffAIDS` and `QuotaCournot`. `checkEquilibrium()` on an AIDS result returns `unavailable / Unsupported model AIDS`, so non-convergence there cannot be audited. Matching is on `class(x)[1L]`, so any new subclass also reports "unsupported".
- **Expected:** make the family an S4 generic or a registry field that downstream packages can set; dispatch with `is()`.

### AT-8. `MASS::ginv` fallback is silent and `MASS` is only in `Suggests`
- **Severity:** low. **Evidence:** SUSPECTED (no singular system was triggered); the 17 `ginv` uses and `Suggests: MASS` are LINES CHECKED.
- **Location:** 17 places, for example `R/MarginsMethods.R:55,122`, `R/ParamsMethods.R:1438`.
- **Expected:** move `MASS` to `Imports` and warn when the pseudo-inverse is used.

### AT-9. Declared R version is too low
- **Severity:** low. **Evidence:** TRACED; LINES CHECKED (`Depends: R (>= 2.10)`).
- **Location:** `DESCRIPTION:15`; generics use `...names()` (R >= 4.1), for example `R/HHIMethods.R:34`.
- **Expected:** raise the floor to 4.1.

### AT-10. `summary()` methods leak `options()` on error
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `R/SummaryMethods.R:160-162,285-287,418-422` set `options(width/scipen)` without `on.exit`.

### AT-11. CES and linear calibration lose precision
- **Severity:** low. **Evidence:** REPRODUCED; the linear cause is SUSPECTED.
- **Location:** `R/ParamsMethods.R:2265,2363,3327`: `optimize()` at default tolerance (about 1e-4) on a hard-coded interval [1, 100]. `R/LinearFunctions.R:114`: `diag(diversions) <- -1.000000001`.
- **What happens:** exactly identified data with true gamma 2.5 returns 2.500004; post-merger price error 3e-7 against 1e-10 for Logit. Linear slopes show a 2.6e-6 error.
- **Expected:** tighten `tol` or solve by root-finding; flag a solution at the interval bound.

### AT-12. `upp()` for Bertrand is in share units, not price units
- **Severity:** low-medium (naming hazard, not a wrong formula). **Evidence:** REPRODUCED.
- **Location:** `R/UPPMethods.R:55-88`.
- **What happens:** in a 6-product Logit example the package gives 0.0168 for product 1; the textbook Σ D_jk (p_k − c_k) is 0.105. The ratio is |∂s_j/∂p_j|. The help page says scales differ across methods.
- **Expected:** offer a price-unit option, or rename.

### AT-13. CI gaps
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `.github/workflows/qa.yml:24` has a `pull_request` job condition but no `pull_request` trigger. Pushes to `master` run only the fast tier (`ioverse.yml`), which skips 25 legacy-parity and 23 sequential-counterfactual tests.

### AT-14. Default Bertrand solver is slow at scale (performance)
- **Severity:** high for large markets. **Evidence:** REPRODUCED.
- **Location:** `R/PricesMethods.R:306-430` with `R/MarginsMethods.R:50-57,137-140`. None of the 11 `nleqslv(` calls passes `jac`; each FOC evaluation builds the full elasticity matrix and does a dense `solve`.
- **What happens:** at n = 500, `simulate()` takes 4.4 s by default against 0.03 s with `solver = "ag"`; prices agree to 1e-9.
- **Expected:** default flat Logit/CES Bertrand to the aggregative solver, or supply an analytic Jacobian.

---

## antitrustBayes (`luciu5/antitrustBayes`)

### AB-1. Simulations use the wrong market's posterior draws for numeric or factor market IDs
- **Severity:** high. **Evidence:** REPRODUCED; LINES CHECKED.
- **Location:** `R/simulate.R:162-229` (`.estimated_simulation_units`) against `R/stan_data.R:168-170`.
- **What happens:** simulation recomputes market and market-year codes with `as.factor()` on `fit@data$market` / `$year`, which `bayes_est` stored as character. The Stan data was coded with `droplevels(as.factor(market))` on the original vector. Numeric IDs therefore sort numerically in Stan but lexically in simulation; factors with a custom level order also differ.
- **Reproduction:** `prepare_stan_data` with markets 1:12 against a mock fit built as `bayes_est` builds it: 11 of 12 units had mismatched `market_index` and `market_year_index`. `.estimated_draw_params` for market "2" returned `a_market[, 5]`. A `c("west", "east")` factor reverses.
- **Consequence:** silently wrong alpha, outside share, cutoff, market intercepts (`R/latent_quality_simulation.R:800,824`) and Stackelberg partition units (`R/stackelberg_bridge.R:202`), including on the default path. Character IDs are unaffected, which is why tests pass.
- **Expected:** `market_index = stan_data$market[idx[1]]` and `market_year_index = fit@data$market_year_idx[idx[1]]` (the latter is set at `R/estimate.R:814`).
- **Test:** markets 1:12 and a reordered factor; indices must equal the Stan maps.

### AB-2. `BayesSim` methods drop failed draws without reporting them
- **Severity:** medium. **Evidence:** TRACED; LINES CHECKED.
- **Location:** `R/methods.R:14-34` (`.apply_to_sims`): `tryCatch(..., error = function(e) NULL)` then the `NULL`s are removed.
- **What happens:** `elast`, `diversion`, `CV` and `HypoMonTest` drop draws that error. With `posterior = TRUE` the returned rows no longer align with `metadata$draw_indices`, so pairing them with price draws by position breaks draw-ID matching.
- **Expected:** keep `NA` placeholders and attach `n_valid` and reasons, as `calcPriceDelta` already does.

### AB-3. Run-time Stan kernels are built by unchecked text substitution
- **Severity:** high. **Evidence:** TRACED.
- **Location:** `R/cmdstan_backend.R:38-110`; the five `sub(..., fixed = TRUE)` calls at lines 73-82.
- **What happens:** the default relative-share path never runs a repo file. The `_relative_panel`, `logit_ordered_panel` and `_sparse` kernels are generated by line-anchored `sub()` and `append` on the base source, with no check that anything was replaced. Some patterns legitimately match zero lines in some kernels. Re-wrapping one Stan line would silently drop the panel likelihood at that site; no ordinary-tier test catches it (`test-relative-panel-targets` is opt-in).
- **Expected:** replace patching with Stan flags or `#include`s, or assert expected per-kernel hit counts.

### AB-4. No automatic CI ever parses or compiles the Stan kernels
- **Severity:** high. **Evidence:** TRACED.
- **Location:** `.github/workflows/ioverse.yml`, `.github/workflows/qa.yml:117-118`.
- **What happens:** push and PR CI has no CmdStan. The Stan job runs only on manual dispatch with `run_stan_tests = true`; the weekly schedule skips it. Seventeen test files instead string-match Stan source (for example `test-collapsed-gaussian-stan-source.R` expects `"real q0 = within;"`), which pins formatting and gives no numerical assurance.
- **Expected:** add a `stanc` syntax check and a fixed-parameter `log_prob` comparison against the existing R dense references to the weekly tier.

### AB-5. Fit diagnostics are never stored or checked
- **Severity:** medium. **Evidence:** TRACED.
- **Location:** `R/estimate.R` (object construction), `R/sampler_backend.R:189`.
- **What happens:** `bayes_est` stores `inference_status = "hmc_unreviewed"` and never records divergences, R-hat or ESS. `simulate`, `bayes_compare` and `bayes_avg` do not check them; `posterior_diagnostics()` is opt-in and threshold-free. The Nutpie backend gives no signal at all.
- **Expected:** store a diagnostic summary at fit time and warn downstream when divergences are positive or R-hat is high.

### AB-6. Draw extraction copies the whole array once per column (performance)
- **Severity:** high. **Evidence:** REPRODUCED (benchmark).
- **Location:** `R/cmdstan_backend.R:327-331`, `R/sampler_backend.R:99-103`: `value <- do.call("[<-", c(list(value), ...))`.
- **What happens:** one N-vector at 4,000 draws took 9.2 s at N = 500, 19.9 s at N = 1000 and 164 s at N = 2000. Direct matrix assignment took 0.03 s with identical output.
- **Expected:** fill by linear index or reshape once.

### AB-7. Threading plumbing is a no-op
- **Severity:** medium. **Evidence:** TRACED.
- **Location:** `R/cmdstan_backend.R:157` (`stan_threads = TRUE`), `R/estimation_backend.R:81-92`.
- **What happens:** no kernel uses `reduce_sum`, yet models compile with threads and `threads_per_chain`, the `antitrustBayes.threads_per_chain` option and `grainsize` are still accepted and do nothing. `doc/stan_performance_audit.md` still describes RStan and RcppParallel.
- **Expected:** drop the flag and plumbing, or implement threading.

### AB-8. Extra Stan data fields are silently dropped
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `R/estimation_backend.R:123-127` reports missing fields by name but ignores extra or dead ones such as `grainsize` and `marginNormInv`.

### AB-9. `bayes_avg` recomputes price change without the zero-price guard
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `R/bma.R:944-953`; the guard exists in `.assemble_unit`. The same function grows matrices with `rbind` in a loop.

### AB-10. Stale leftovers
- **Severity:** low. **Evidence:** TRACED.
- `data-raw/check_divs.R` and `data-raw/run_cutoff.R` call `rstan::`, which is no longer a dependency.
- `src/` holds only stale RStan-era `.o` files (git-ignored).
- `tmp_lib` holds `antitrust` 0.99.40.
- The fit class for CES demand is named `BayesLogit`.

---

## trade (`luciu5/trade`)

All `trade` entries except `TR-8` were found by a helper agent. Treat them as RELAYED unless marked otherwise.

### TR-1. Quota summaries omit the quota rent from producer surplus
- **Severity:** high. **Evidence:** RELAYED.
- **Location:** `R/summary-methods.R:53-66`; root cause `AT-3`.
- **Reproduction:** `bertrand_quota("logit", ..., quotaPost = c(Inf, Inf, .7))`. The quota-bound product's post margin is reported as 0.300 (the supplied pre-policy margin) against 0.379 from `(pricePost − mcPost)/pricePost`.
- **Consequence:** producer surplus omits the quota rent, so "Foreign Firm Harm" and "Net Harm" are overstated, or `NA` when that margin was not supplied. `compare()` inherits the error.
- **Why tests miss it:** `tests/testthat/test-policy-accounting.R:103-134` compares the summary to `calcProducerSurplus` itself.
- **Expected:** use `(pricePost − mcPost) · q` for constrained products; add a hand-identity test.

### TR-2. Misspelled `simulate()` arguments return the baseline
- **Severity:** high. **Evidence:** RELAYED; LINES CHECKED (the method takes `...` and forwards it).
- **Location:** `R/TradeArchitecture.R:516-524`.
- **What happens:** `simulate(fit, tarifPost = x)` returns the unchanged baseline with no error; `control.equ` passed this way is also ignored. A typo reads as "no policy effect".
- **Expected:** whitelist arguments, as `TariffGameFit` already does.

### TR-3. `NA` tariffs silently become 0
- **Severity:** low-medium. **Evidence:** REPRODUCED by helper; LINES CHECKED (`tariff[is.na(tariff)] <- 0`).
- **Location:** `R/trade-utils.R:9,23`.
- **Expected:** error on `NA`, or require an explicit zero.

### TR-4. A partial `control.equ` replaces the defaults and crashes
- **Severity:** low-medium. **Evidence:** RELAYED; LINES CHECKED (`model@control.equ <- control.equ`).
- **Location:** `R/trade-utils.R:120-126` (`.trade_calibrate_model`).
- **What happens:** a partial list fails with "'ftol' is not a valid finite number".
- **Expected:** merge with the class defaults (`utils::modifyList`).

### TR-5. `compare()` errors on second-score auction and bargaining tariff results
- **Severity:** medium. **Evidence:** RELAYED.
- **Location:** `R/Comparison.R:53-71` registers `comparison_data` class by class and omits `Tariff2ndLogit` and both bargaining classes; the error is "Unsupported Bertrand subclass".
- **Expected:** register on the `TariffBertrand` union.

### TR-6. Two calibration routes give different answers on the same data
- **Severity:** medium. **Evidence:** RELAYED.
- **Location:** `R/TariffClasses.R:73`: the "standard" logit Bertrand class extends `LogitALM`, which estimates an outside share.
- **What happens:** `trade::calibrate("logit", "bertrand")` and `antitrust::calibrate` followed by `as_trade_fit` give post prices 0.04415 and 0.04431.
- **Expected:** rename the variant or align it with `antitrust`.

### TR-7. Least-squares Cournot calibration reports no fit quality
- **Severity:** medium-low. **Evidence:** RELAYED.
- **Location:** `R/TariffCournot-methods.R:157-161`.
- **What happens:** with inconsistent inputs the baseline re-solved at 9.11 against an observed price of 10, with no warning.

### TR-8. README tells users to call `calcDiagnostics()` where it has no method
- **Severity:** medium. **Evidence:** REPRODUCED.
- **Location:** `README.md:94-96`.
- **What happens:** `calcDiagnostics()` errors ("unable to find an inherited method") on the promoted fit, on the simulated result and on the `route = "standard"` `TradeFit`. It works only on the original `antitrust` fit.
- **Expected:** add methods, or change the README to say `calcDiagnostics(fit)` on the original fit.

### TR-9. `man/` and `NAMESPACE` are out of sync with the roxygen source
- **Severity:** medium. **Evidence:** REPRODUCED (roxygen run on a copy).
- **What happens:** eight Rd files differ after ignoring the CRLF/LF mix. `man/counterfactual.Rd:62-64` documents `combine` differently from `R/Counterfactual.R:43-45`; `man/antitrust-reexports.Rd` and `man/trade-model-registry.Rd` also differ. Regeneration adds `exportMethods(CV)`, `exportMethods(calcMC)` and `exportMethods(calcShares)`.
- **Expected:** regenerate, or declare `man/` hand-maintained.

### TR-10. Smaller items
- **Evidence:** RELAYED.
- A short `prices` vector raises an error about `tariffPre`.
- `.sim_legacy` is exported.
- `QuotaCournot` (`R/QuotaClasses.R:19`) is dead code.
- Neither `trade` nor `vertical` warns when a statutory tariff rate is passed raw instead of through `tariff_rate()`.

---

## vertical (`oligopod/vertical`)

### VE-1. Unknown `simulate()` arguments are swallowed on the non-policy path
- **Severity:** medium. **Evidence:** REPRODUCED.
- **Location:** `R/VerticalCounterfactualMethods.R:311`, `R/NetworkTiers.R:40`.
- **What happens:** `simulate(<VerticalFit>, cf, bogus = 1, control.eq = list(maxit = 1))` returns a result with no error. A misspelled solver control (`control.eq` for `control.equ`) has no effect.
- **Expected:** whitelist dots; `VerticalTradeFit` already rejects extras at `R/VerticalQuotaSolver.R:3`.

### VE-2. `NA` tariffs silently become 0
- **Severity:** low-medium. **Evidence:** REPRODUCED; LINES CHECKED.
- **Location:** `R/VerticalTradePolicy.R:93`.

### VE-3. Negative tariffs are accepted on one path and rejected on the other
- **Severity:** low. **Evidence:** REPRODUCED.
- **Location:** accepted on the two-tier path; rejected on the graph path at `R/SupplyChainPath.R:141`.
- **Expected:** one tariff domain across both paths.

### VE-4. Input errors do not name the offending input
- **Severity:** low. **Evidence:** REPRODUCED.
- `calibrate(..., shares = c(.15, .2, NA))` fails with "missing value where TRUE/FALSE needed".
- Short `prices` gives "'labels', 'shares', and 'subset' must all have the same length".
- **Expected:** validate up front in `calibrate()`.

### VE-5. A `costs` change mixes proportional and additive units
- **Severity:** low-medium. **Evidence:** SUSPECTED (read, not run).
- **Location:** `R/SupplyChainPath.R:123-126`: proportional for ordinary products, additive for products in second-score auction markets, in the same argument.
- **Expected:** separate fields, or an explicit error in a network with both market types. Changing this alters semantics, so validate and agree the design before fixing.

### VE-6. Test suite fails on an unlisted BLAS
- **Severity:** high for maintenance. **Evidence:** REPRODUCED (full suite; R 4.5.2 with MKL 2019).
- **Location:** `tests/testthat/test-network-examples.R:98` fails 8 expectations, all on Tempur Sealy fit 11.
- **What happens:** the legacy `profile = FALSE` `BBoptim` calibration follows a BLAS/LAPACK-dependent path. The test requires one of five platform reference files to match all eight data-case states at 1e-6. The references differ from each other by about 2e-5 relative. The review host matched `x86-internal` and `arm-internal` to 1e-13 on every failing field, so earlier states had eliminated them.
- **Expected:** compare the legacy path at its real precision (about 1e-4 relative), or assert fixture parity only on the deterministic profile path.

### VE-7. Model state is carried in `attr()` keys that are easily dropped
- **Severity:** high for maintenance. **Evidence:** TRACED.
- **Location:** 14 keys, including `vertical_trade_policy`, `vertical_pre_subset`, `vertical_bargaining`, `vertical_cost_state_initialized`, `vertical_auction_shift`, `pricing_layout`. Methods branch on their presence, for example `R/VerticalCostMethods.R:12-25`, `R/VerticalEquations.R:34`.
- **What happens:** any `new()`, slot copy or `initialize` drops them and changes which equations are solved. `calcMC` has three behaviours depending on two attributes.
- **Expected:** promote to slots, or one validated `state` list slot.

### VE-8. Pseudo-inverse fallback is silent and near-singular systems are unflagged
- **Severity:** low. **Evidence:** SUSPECTED.
- **Location:** `R/VerticalEquations.R:112` (`.vertical_solve_linear`). Only consolidated pricing has a guard (`R/VerticalPricesMethods.R:136-144`).
- **Expected:** record `rcond` in diagnostics.

### VE-9. Default graph solver uses no Jacobian (performance)
- **Severity:** medium. **Evidence:** REPRODUCED (`ci/benchmark-networks.R`, 15 markets).
- **Location:** `R/NetworkSolver.R:6`; also nested two-tier Newton at `R/VerticalSolvers.R:23`.
- **What happens:** Newton (default) 142 residual calls, 3.54 s; Broyden 53 calls, 1.11 s; BB 19 calls, 0.75 s; fixed point 23 calls, 0.59 s. Nested-100 equilibrium takes 432 ms against 33 ms for flat Logit. The game already computes analytic slopes.
- **Expected:** pass an analytic `jac`, or default to Broyden/BB above a size threshold.

### VE-10. Smaller items
- **Evidence:** TRACED.
- `R/VerticalDisplayMethods.R:142-144` sets `options(width)` without `on.exit`.
- `specify()` is exported but always errors.
- `VertBarg2ndLogitNests` is exported but unsupported.
- `ci/benchmark.R` aborts every workload on an R build without memory profiling, because `Rprofmem` sits inside the timed `tryCatch`.
- `supportedModels()` hard-codes its capability flags (`R/VerticalRegistry.R:108-110`), and `R/Comparison.R:7` hard-codes a class list.

---

## financial (`luciu5/financial`)

### FI-1. `mktSize` is not reordered with the data rows
- **Severity:** high. **Evidence:** REPRODUCED; LINES CHECKED.
- **Location:** `R/DebtCounterfactual.R:179-192`: rows are sorted with `order(ownerPre, productID, marketID)` and `mktSize = mktSize` is passed through unsorted.
- **What happens:** sizes bind to alphabetically sorted market IDs. Relabelling market "1" as "z" with identical data and `mktSize` changed the fitted alphas from (−0.94, −1.08) to (−1.065, −0.946) and changed post-merger prices. The effect was small only because the two sizes were close (0.91 and 1.12). The documentation says only "length m vector"; the default is built from `unique(marketID)`, which is appearance order.
- **Expected:** require a named `mktSize`, or reorder it with the rows.
- **Test:** relabelling markets must leave the fit unchanged.

### FI-2. `%||%` is used but never defined or imported
- **Severity:** medium. **Evidence:** TRACED; LINES CHECKED (12 uses, no definition, `Depends: R (>= 4.0)`).
- **Location:** for example `R/BankBalanceSheet.R:37`, `R/BankCounterfactual.R:25-65`.
- **What happens:** base R provides the operator only from 4.4, so the package breaks on R 4.0 to 4.3. Not run on an old R.
- **Expected:** define it internally with standard semantics, or raise the R floor to 4.4.

### FI-3. Unbalanced panels crash; conformable ones may misalign
- **Severity:** medium. **Evidence:** crash REPRODUCED; silent misalignment SUSPECTED.
- **Location:** `R/DebtEquilibrium.R:402-407,574-577,801-803` reshape with `matrix(x, nrow = nMarkets)`, assuming every product appears in every market.
- **What happens:** an unbalanced panel dies with "subscript out of bounds".
- **Expected:** validate balance in `logit.debt` with a clear message.

### FI-4. `isMax = TRUE` warns on the package's own valid example
- **Severity:** low. **Evidence:** REPRODUCED.
- **Location:** `R/DebtEquilibrium.R:706` masks with `owner > 0` on a character vector, and the eigenvalue sign test is applied to the Jacobian of `p − mc − margin`.
- **What happens:** "not positive definite" on the valid three-product example, pre and post.
- **Expected:** repair or remove the check.

### FI-5. A failed default-risk calculation is swallowed
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `R/DebtCounterfactual.R:251-254` stores the error in `diagnostics$uncertainty_delta$error`.

### FI-6. Posterior summaries silently drop non-finite draws
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `R/BankCounterfactual.R:158-161`.

### FI-7. `simulate_beta_portfolio_liquidity(seed =)` leaves the global RNG changed
- **Severity:** low. **Evidence:** TRACED.
- **Location:** `R/BankRisk.R:11`; `history_for_markets` restores it correctly.

### FI-8. Smaller items
- **Evidence:** TRACED.
- The summary column `leverage` actually holds pre-merger party profit (`R/DebtSummary.R:114`).
- A validity message in `R/DebtClasses.R` reads "At least4elements".
- `R/DebtSummary.R:162` keeps a knowingly dead branch.
- `ci/README.md` says `antitrust` `master`; `AGENTS.md` says `main`.

### FI-9. Debt fits are slow (performance)
- **Severity:** medium. **Evidence:** REPRODUCED (profile).
- **Location:** `R/DebtEquilibrium.R:197-226` runs a separate `integrate` for each of the 2n outputs per segment, recomputing the same `qbeta` draws; `calcMC` (`:755`) uses finite-difference L-BFGS-B over the same integrals.
- **What happens:** a two-market, eight-row fit takes 5.9 s; 91% in `.debt_survival_moments`, 79% in `integrate`; one post-merger price solve makes 342 survival-moment calls.
- **Expected:** one vector-valued quadrature per segment on shared nodes.

---

## coordination (`luciu5/coordination`)

### CO-1. Core-fringe CES calibration silently returns gamma at the search bound
- **Severity:** medium. **Evidence:** REPRODUCED; LINES CHECKED.
- **Location:** `R/CoreFringe.R:128-147` (`.cf_ces_calibrate`): `stats::optimize` on [1 + 1e-7, 100] with no boundary flag.
- **Reproduction:** `core_fringe(..., margins = rep(.004, 4), demand = "ces")` returns gamma = 100 with implied margins of 1 to 1.8% against 0.4% observed.
- **Related:** the Stackelberg twin at `R/StackelbergCES.R:127` expands its bounds and reports `boundary`; on the same input it fails with an uninformative "price equilibrium solver failed".
- **Expected:** share one calibrator and warn or stop at a bound.

### CO-2. `%||%` has non-standard semantics
- **Severity:** medium (trap for maintainers). **Evidence:** TRACED; LINES CHECKED.
- **Location:** `R/Stackelberg.R:78`: `` `%||%` <- function(x, y) if (is.null(x) || !length(x)) y else x[[1L]] ``.
- **What happens:** it returns only the first element of `x`. `antitrust` defines the standard operator and `financial` relies on base R's.
- **Expected:** rename it (for example `.first_or`).

### CO-3. Defaults assigned inside a validity function are discarded
- **Severity:** medium. **Evidence:** TRACED.
- **Location:** `R/PriceLeadershipClasses.R:184-200` assign to `object@slopes` inside a validity function, which S4 throws away. `:36-121` and `:150-278` are the same validity block twice.
- **Expected:** move the defaults into `ple.blp`; share one validator.

### CO-4. `supportedModels()` disagrees with the Grim Trigger whitelist
- **Severity:** low-medium. **Evidence:** TRACED.
- **Location:** `R/Diagnostics.R:5-37` lists 6 Grim demands; the whitelist at `R/GrimTriggerMethods.R:120` accepts 9 classes.
- **Expected:** derive both from one table.

### CO-5. Smaller items
- **Evidence:** TRACED.
- `calcPrices` for the Stackelberg classes accepts `isMax` and ignores it (`R/StackelbergEquilibrium.R:127`).
- `stackelberg()` (`R/Stackelberg.R:157-200`) and `.cf_constructor` (`R/CoreFringe.R:257-282`) duplicate input validation.
- `.cf_finish_fit` (`R/CoreFringe.R:332-350`) stores the same residuals under about ten alias names.

---

## iopolicy (`luciu5/iopolicy`)

### IP-1. `fake_market(seed = NULL)` returns the same market on every call
- **Severity:** high. **Evidence:** REPRODUCED (twice); LINES CHECKED.
- **Location:** `R/synthetic_market_generation.R:30-46` (`.iopolicy_begin_rng`). Same defect and fix as `AT-4`.

### IP-2. `simulate_markets` swallows every generator error
- **Severity:** medium. **Evidence:** RELAYED; LINES CHECKED (`tryCatch(..., error = function(e) e)`).
- **Location:** `R/simulate_markets.R:49-52`.
- **What happens:** an argument typo returns a 100%-rejected batch with no warning.
- **Expected:** distinguish rejection from error; stop when every attempt errors.

### IP-3. Adjacent base seeds share all but one market
- **Severity:** medium. **Evidence:** RELAYED.
- **Location:** `R/simulate_markets.R:47`: batch seeds are base + index.

### IP-4. Name clash with `antitrust`
- **Severity:** high for maintenance. **Evidence:** RELAYED (grep, diff).
- **What happens:** `antitrust` exports its own `fake_market`, `simulate_markets`, `synthetic_market` and `realize_market` (`antitrust/NAMESPACE:50,82,87`), a renamed and since-extended fork. Loading `iopolicy` overwrites `antitrust`'s S3 print methods. No sibling imports `iopolicy` and the hub installer omits it. `iopolicy::fake_market` uses `outside_margin` (a level markup) where `antitrust::fake_market` uses `reference_margin` (proportional).
- **Expected:** make `antitrust` import it, or archive it.

### IP-5. Smaller items
- **Evidence:** RELAYED and TRACED.
- `R/realize_market.R:15` dispatches on a class that is always `SyntheticMarket`, so only one adapter can exist per session.
- `DESCRIPTION` URL points at `luciu5/iopolicy`; licence field differs from the other packages.
- `NAMESPACE:1` says "Generated manually" while `DESCRIPTION` declares roxygen.
- No `AGENTS.md` and no CI.

---

## competitiontoolbox (`luciu5/competitiontoolbox`)

All entries RELAYED.

### CT-1. Shiny inputs are not validated
- **Severity:** medium. **Evidence:** RELAYED (ran).
- **Location:** `inst/ct_shiny/R/modelRegistry.R:206` (`normalize_model_inputs`).
- **What happens:**
  - A quota typed as 75 (for 0.75) runs silently as non-binding.
  - A trailing space in an owner name yields a 0% merger effect.
  - A blank elasticity gives a raw S4 slot error.
- **Expected:** range-check and `trimws` in `normalize_model_inputs`.

### CT-2. A hidden simulation fires at startup
- **Severity:** low. **Evidence:** RELAYED (`testServer`).
- **Location:** `inst/ct_shiny/server.R:158`. Add `ignoreInit = TRUE`.

### CT-3. Generated scripts are mostly untested
- **Severity:** medium. **Evidence:** RELAYED.
- **Location:** `inst/ct_shiny/R/mergersTemplateCode.R:27-124` and `R/tradeTemplateCode.R` re-implement the input translation as strings; only 4 of the 34 generated scripts are replay-tested by default.

### CT-4. The model registry is hand-copied into six files
- **Severity:** high for maintenance. **Evidence:** RELAYED.
- **Location:** `inst/ct_shiny/R/modelRegistry.R:1-86`, re-encoded in `ui.R:385-553`, `Inputs/reactiveInputs.R:25-66`, `server.R:76-92`, `Simulations/mergersSims.R:62-77` and the tests. `AGENTS.md` implies the list is derived from upstream; it is only validated against upstream in tests.

---

## ioverse hub (`oligopod/ioverse`)

### HUB-1. Installer minimum versions are wrong and the check fails
- **Severity:** medium-high. **Evidence:** REPRODUCED by two agents; LINES CHECKED.
- **Location:** `tools/install_ioverse.R:7-16`.
- **What happens:** `Rscript --vanilla tools/update-requirements.R .. --check` fails with "Regenerate installer requirements".

  | Requirement | Installer | DESCRIPTION |
  |---|---|---|
  | `cmdstanr` | 0.9.0 | >= 1.0.0 |
  | `posterior` | 0 | >= 1.8.0 |
  | antitrust | 9021 | 1.0.1.9028 |
  | coordination | 0.1.1.9006 | 0.1.1.9008 |
  | vertical | 0.3.1.9026 | 0.3.1.9035 |
  | financial | 0.2.0.9009 | 0.2.0.9012 |
  | antitrustBayes | 0.3.0.9006 | 0.3.0.9007 |

  The package floors lag but are still valid floors. The `cmdstanr` and `posterior` minima are wrong: the installer can report success while `antitrustBayes` cannot load.
- **Expected:** regenerate, and run `update-requirements.R --check` in CI.

### HUB-2. Almost nothing runs on push
- **Severity:** high. **Evidence:** TRACED (workflow read, re-checked).
- **Location:** `.github/workflows/ordinary-use.yml:27-41` runs only `test-verifier.R` and `test-install-ioverse.R`. The release-tooling tests and all `ci/check-*.R` run weekly or manually. `tests/test_field_review.py` and `experiments/` are in no workflow.
- **Expected:** add the 26-second Python suite (`python3 -B -m unittest discover -s ci/release`) to the `quick` job.

### HUB-3. The installer test mocks every install and load call
- **Severity:** medium. **Evidence:** RELAYED.
- **Location:** `tests/test-install-ioverse.R:28-58`. It tests planning logic only.

### HUB-4. No single source of truth for the package list
- **Severity:** high for maintenance. **Evidence:** RELAYED.
- **Location:** hard-coded in more than 15 places, including `tools/install_ioverse.R:4-18`, `tests/test-cohort.R:5` (`== 7L`), `ci/attachments.R`, `ci/economics.R:9`, `ci/release/check_release_manifest.py:21-44`, `ci/release/release_workflows.py:29-37`, `ci/release/check_release_workflows.py:28-36`, `ci/release/expected.csv`, three workflows, `llms.txt:16-22`, `README.md:25-35`.
- **What happens:** `iopolicy` is in none of them, and the three dependency graphs disagree with each other.
- **Expected:** one `packages.json` read by R, Python and a workflow matrix.

### HUB-5. Docs describe CI that does not exist
- **Severity:** medium. **Evidence:** TRACED by two agents.
- `tools/README.md:60-61` and `ci/release/README.md:99-100` claim Windows and macOS runs; every job in `.github/workflows/*.yml` is `runs-on: ubuntu-latest`. `ci/README.md:131-135` correctly says Linux only.
- `tools/README.md:75-78` describes a `tools_sha` calling convention that no sibling uses; all seven call `fast.yml@main` unpinned.
- `ci/release/README.md:17` uses the example ID `my-release`, which `push_coordinated_release.py:77` rejects.
- `ci/release/expected.csv` holds an undated old snapshot (antitrust 1.0.1.9009, vertical 0.3.1.9004).
- `ci/release/README.md:26` names `artifacts/` as the default handoff directory; it does not exist and `/artifacts/` is git-ignored.

### HUB-6. Lean-to-code links can drift unnoticed
- **Severity:** medium. **Evidence:** RELAYED.
- **What happens:** all 136 pinned links resolve, but 11 cited R files have changed since their pins. Nothing lints links or ties a theorem to a `ci/check-*.R`. `lean/check.sh` audits only theorem names and axioms.

---

## Documentation defects

Factual errors and broken references only. Each line is REPRODUCED or TRACED against the source by the reviewing agent unless marked.

### antitrust
- **DOC-AT-1 (high).** `MODEL_MAP.md:13-52`: most `R/...#Lnnn` links no longer point at the named definition. Examples: `:19` links `auction2nd.logit` to `R/Auction2ndLogitFunctions.R#L117` (an example line); `:9` links `checkEquilibrium` to `R/Equilibrium.R#L203` (the generic is at 211); `calcPrices(Logit)` is listed at L276 but is at 306. The 40 model rows do match `supportedModels()`. Regenerate with `Rscript ai/package_audit/generate_api_inventory.R` and add a CI check.
- **DOC-AT-2.** `README.md:197-198` sends contributors to `TEST_SUITE_AUDIT.md`, now a 9-line historical stub. The tiers are in `tests/testthat/TESTING.md`.
- **DOC-AT-3.** `AGENTS.md:1` says not to recreate the `refactor` branch; it still exists locally and on origin. The file has no title, layout or test command.
- **DOC-AT-4.** `ai/`: eight unlabelled notes. `ai/PERFORMANCE_ANALYSIS.md` and `ai/THEORETICAL_VERIFICATION.md` analyse `PriceLeadershipFunctions.R`, which moved to `coordination`. `ai/implementation_plan.md:14,22,29` link to `file:///d:/Projects/...`. `ai/package_audit/audit_report.md:74-75` cites a file that does not exist.
- **DOC-AT-5.** `NEWS.md` has no entry for any of the 18 shipped example markets and skips .9006, .9013 and .9014.
- **DOC-AT-6.** `DESCRIPTION`: `Date: 2026-12-09` at a version committed 28 Dec; `Config/roxygen2/version: 8.0.0` beside `RoxygenNote: 7.3.2`.
- **DOC-AT-7.** `man/checkEquilibrium.Rd` and `man/setRetention.Rd` lack the roxygen header, so roxygen skips them. Regenerating changes five other Rd files.
- **DOC-AT-8.** `cran-comments.md` describes 1.0.1 and ends "Refresh these results".
- **DOC-AT-9.** 36 non-class help pages have no examples; no `inst/CITATION`.

### antitrustBayes
- **DOC-AB-1 (high).** `doc/README.md` links only 21 of 57 top-level notes, 4 of 32 in `performance_audit/` and 2 of 22 in `stackelberg/`. Unlinked notes call superseded state current: `doc/collapsed_gaussian_math.md:4` says "current specification-8"; the code is at specification 15 (`R/helpers.R:1305`). `AGENTS.md:7-9` tells agents the index owns the current agenda.
- **DOC-AB-2.** `README.md:140` gives the default as `share_residual_model = "demand_shock"`; the formal default is `"auto"` (`man/bayes_est.Rd:56,342-344`).
- **DOC-AB-3.** `README.md:149` says "needs CmdStan 2.37.0 or later"; no other file or check states a minimum, and CI pins 2.39.0 (`.github/workflows/qa.yml:137`).
- **DOC-AB-4.** `NEWS.md:28` states `antitrust 1.0.1` and `coordination 0.1.1`; `DESCRIPTION:27,29` requires `>= 1.0.1.9020` and `>= 0.1.1.9006`.
- **DOC-AB-5.** Broken links: `doc/stackelberg/results_index.md:62`, `doc/stackelberg/evidence_normalization_contract.md:80`, `doc/stackelberg/single_market_normalization_review.md:4` (points to `/tmp/...`).
- **DOC-AB-6.** `AGENTS.md` says "four Stan kernels"; there are four plus four legacy copies, three includes and about seven generated variants.
- **DOC-AB-7.** 40 of 49 help pages have no examples. `man/bayes_market.Rd:36-38` describes the function by internal slots and never states the units or sign of `margins`. `man/compare.Rd` has no `\value`. `doc/README.md:3-6` and `:51-54` repeat the same paragraph.

### trade
- **DOC-TR-1.** `cran-comments.md:1-2,15` describes v0.8.6 against `antitrust` 0.99.33 and says there are no downstream dependencies; `competitiontoolbox` imports `trade`.
- **DOC-TR-2.** `artifacts/trade_refactor_migration_report.md:3-20` lists 9 registered paths as "current"; `supportedModels()` returns 25 rows.
- **DOC-TR-3.** `NEWS.md` has no 0.9.1.9006 entry; `AGENTS.md` gives no test command; hand-written docs are split between `doc/` and `docs/`.

### vertical
- **DOC-VE-1.** `docs/supply-chain-plan.md:3-5,25` tells readers to use a `research/supply-chain` branch; the work is on `main`. Its status table (`:9,14-15`) says networks are acyclic and several features "remain research extensions" that `NEWS.md` records as shipped. `docs/network-economics.md:1` is still titled "Phase 0 working note"; `docs/network-performance.md:62` calls the implemented circular specification a "proposal".
- **DOC-VE-2.** Eleven Rd files are hand-written and `NAMESPACE` has hand-appended exports, while `NAMESPACE:1` says "Generated by roxygen2: do not edit by hand". `man/compare.Rd` has no `\value`; `man/network_bargaining.Rd` and `man/network_reports.Rd` have neither `\usage` nor `\value`.
- **DOC-VE-3.** `README.md:42,100` link `docs/*.md` relatively, which will not resolve on the pkgdown site.

### coordination
- **DOC-CO-1.** `DESCRIPTION:5` has `Date: 2026-11-01` at a version committed 2026-12-28. `cran-comments.md:5` says three vignettes; there are four. Seven Rd files are hand-maintained.

### financial
- **DOC-FI-1.** `R/BankCounterfactual.R:81` documents `data` as "Selected-year Stan data from stability" (an unexplained private project name); `:108` says to simulate "with a pair of holding-company IDs" while the README uses an `ownerPost` vector (`README.md:108`).
- **DOC-FI-2.** `design/ARCHITECTURE.md` reads "Status: FROZEN", lists "Bank calibration strategy: TBD" and contains personal paths (`~/Projects/completed/MergerDebt`, `/tmp/antitrust-refactor`).
- **DOC-FI-3.** Ten of 14 function pages have no examples, including `bank_fit` and `debt_fit`; `plotBeta` and `BankMarket-methods` have no `@return`.
- **DOC-FI-4.** README examples print implausible magnitudes with no comment: about +1,657 bp on loan rates (`README.md:82-113`) and a 0.78 pre-merger default probability (`:55-66`). See `VIG-1`, `VIG-3`.

### iopolicy
- **DOC-IP-1 (high).** `artifacts/iopolicy_architecture.md:21-31` and `artifacts/refactor_stack.md:6,18-21` say `antitrust` and `trade` depend on `iopolicy` and that `antitrust` CI installs it. Neither package references it anywhere.
- **DOC-IP-2.** `artifacts/synthetic_market_design.md:11,30` and `NEWS.md` say `n_products` is a common count; the code accepts a per-firm vector (`R/synthetic_market_generation.R:114-116,168-170`).
- **DOC-IP-3.** `README.md:7` spells "iovrse". No examples on any function page.

### competitiontoolbox
- **DOC-CT-1.** `cran-comments.md:1-4` covers 0.9.0 with old dependency floors; `CRAN-RELEASE` still says "submitted to CRAN on 2021-05-20 ... delete this file".
- **DOC-CT-2.** `ct_shiny`, `antitrust_shiny` and `trade_shiny` have no `@return`.

### hub
- **DOC-HUB-1.** `iopolicy` appears nowhere in `README.md`, `llms.txt`, `sitemap.xml` or `_config.yml`.
- **DOC-HUB-2.** The hub never states the dependency graph or which package to start with.
- **DOC-HUB-3.** `ci/README.md:1` has no title or introduction; its table (`:41-49`) lists 7 of the 21 `ci/check-*.R` scripts; it uses `/tmp/...` paths.
- **DOC-HUB-4.** `AGENTS.md:1-7` names only the release unit tests as a check.
- **DOC-HUB-5.** `sitemap.xml` omits both `experiments/` pages that the README links. "Luna sessions" is never defined (`experiments/field-study/README.md:3`).

---

## Vignette defects

All 26 source vignettes knit without error against current source; no chunk is broken and no signature is out of date. The defects below are in what the examples show. REPRODUCED means the reviewer ran the chunks.

- **VIG-1 (high).** `financial/vignettes/bank-liquidity-merger.Rmd:24,62`: the only bank example gives loan rates of 5% → 22.5% and 20.7% (+1,657 bp), both deposit rates at the zero floor, and pooling that "saves 0.0060 dollars per year". The corner solution hides the vignette's own question. Re-parameterise (`alpha_bar_* = log(3)` is far too inelastic for decimal rates). REPRODUCED.
- **VIG-2 (medium).** `trade/vignettes/cournot-tariffs.Rmd:36-62`: every domestic price changes by exactly 0.00% while output rises 22%, because the no-outside-good Logit-Cournot model anchors the first product's price. The fit is poor (fitted margin 16% against 38.3% observed). The headline "14.4% under Bertrand and 10.1% under Cournot" rests on this. REPRODUCED.
- **VIG-3 (medium).** `financial/vignettes/debt-default-merger.Rmd:36`: a 77.8% baseline default probability with no comment. REPRODUCED.
- **VIG-4 (medium).** `financial/vignettes/debt-default-merger.Rmd:17,267,171-175`: cites `@debt2026` in the intro and `@debt2025` at the table, and uses "Figure 6", "Table 5", "Appendix E.5" without saying which version's numbering. Line 208 reuses `fit` as a loop variable, overwriting the tutorial fit.
- **VIG-5 (medium).** `vertical/vignettes/linked-supply-chain-merger.Rmd:370`: adding a second supplier raises the incumbent's negotiated price from 2.18 to 3.21 (+47%) with no explanation. REPRODUCED; the model math was not derived, so this may be a code issue. Validate the economics before editing prose.
- **VIG-6 (medium).** `vertical/vignettes/production-network.Rmd:27,64` uses `alpha = 1` (positive) while `linked-supply-chain-merger.Rmd:44` uses and reports alpha = −1; neither flags the difference. The title question is never answered with a number (+0.0088 without the tariff, +0.0097 with it).
- **VIG-7 (medium).** The same PNB market carries three outside shares with no cross-reference: 1.5% (`antitrustBayes/vignettes/pnb-merger.Rmd:63`), 20.3% (`posterior-workflow.Rmd:95`) and 46.362% (`antitrust/vignettes/Models.Rmd:831`). `pnb-merger.Rmd:87-89` shows rates roughly halving (−49%, −57%) and does not interpret them.
- **VIG-8 (medium).** `antitrust/vignettes/Architecture.Rmd:14` opens with a tariff-after-merger question it never answers.
- **VIG-9 (medium).** `coordination/vignettes/coordination.Rmd:69-98`: `C`, `D` and `P` are payoffs in a market whose firms are named C and D.
- **VIG-10 (low).** `iopolicy/vignettes/reproducible-market-designs.Rmd:19` typo "iovrse"; lines 144-145 link to `luciu5/*` raw `.Rmd` files. `competitiontoolbox/vignettes/gui-to-r-merger.Rmd:151` computes `basket` and never shows it; lines 243-248 link to `.Rmd` sources.
- **VIG-11 (low).** Four `vertical` vignettes (getting-started, production-network, mixed-markets, quality-mix) lack the `collapse`/`comment = "#>"` setup. No vignette sets `fig.cap`. Sibling links mix relative `.html`, absolute pkgdown and GitHub `.Rmd` URLs, and `luciu5` with `oligopod`.
- **VIG-12 (coverage).** Missing vignettes: a tariff combined with a merger in `trade` (its `DESCRIPTION` leads with it); a getting-started vignette for `financial`; `millerCoors` in `coordination`; `merger_decision` and `as_antitrust_fit` in `antitrustBayes`; `antitrustBayes` → `trade`, which `information-sets.Rmd:153` asserts but never shows.

---

## Not filed as bugs

The review also made structural recommendations that are design work, not defects. They are listed here so nobody assumes this file is the whole review:

- De-duplicate the eight Stan kernels (14.6k lines) with `#include` files.
- Replace per-combination S4 classes and exact class-name lists with registries in `antitrust`, `trade`, `vertical`, `coordination` and `financial`; unify the five separate `supportedModels()` definitions.
- Split very large files and functions (`antitrust/R/ParamsMethods.R`, `antitrustBayes` `bayes_est`, `vertical` `.sc_game`).
- Retire two of `trade`'s three coexisting API generations.
- Add a code map and test commands to each `AGENTS.md`.
- Unify naming across packages: the sign of alpha, the bargaining weight (`β`, `b`, `bargaining_power`, `power`), the discount factor (`discount`, `timingParam`), and `calibrate()` against `calibrate_model()`.

## What the review did not cover

- No Stan compilation, sampling or `log_prob` evaluation; the Stackelberg kernels and the Nutpie backend were not reviewed.
- `antitrust`: BLP, synthetic markets, bargaining, Stackelberg, entry and exit counterfactuals; auctions are unverified.
- `trade`: BLP, Stackelberg and core-fringe promotion, AIDS and CES-Cournot numerics.
- `vertical`: calibration internals, the circular derivations, labor and Cournot graph modules.
- `financial`: partial-market and three- and four-market debt paths; bank gradient derivations.
- Extended and nightly test tiers in every repo; `R CMD check`; any Lean build; external URLs and DOIs.
