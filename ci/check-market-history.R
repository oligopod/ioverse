# Cross-package integration for retained market history, branching and trade
# accounting promotion. Run after installing the history API cohort.
required <- c(antitrust = "1.0.1.9041", coordination = "0.1.1.9012",
              trade = "0.9.1.9024", financial = "0.2.0.9024")
for (pkg in names(required)) {
  actual <- as.character(utils::packageVersion(pkg))
  if (utils::compareVersion(actual, required[[pkg]]) < 0L)
    stop(pkg, " ", required[[pkg]], " or newer is required; found ", actual,
         " at ", find.package(pkg), call. = FALSE)
}
for (symbol in c("branch_path", "market_at", "checkEquilibrium", "transition_ok"))
  stopifnot(symbol %in% getNamespaceExports("antitrust"))

# The full internal report stays private. Exercise the public summary here.
for (pkg in c("antitrust", "financial"))
  stopifnot(!any(c("checkTransition", "audit_transition") %in% getNamespaceExports(pkg)))

close_to <- function(x, y, tol = 1e-7) {
  stopifnot(isTRUE(all.equal(unname(x), unname(y), tolerance = tol)))
}
assert_path <- function(path) {
  stopifnot(isTRUE(antitrust::transition_ok(path)),
            nrow(antitrust::transition_ok(path, details = TRUE)) == 0L)
  for (i in seq_along(path@steps))
    stopifnot(isTRUE(antitrust::transition_ok(path, i)))
}

# Bertrand savings are applied after the ownership change. Each branch reuses
# the same retained prefix, then tests full named duties and product exit.
p <- c(A = 10, B = 11, C = 12, D = 13)
s <- c(A = .18, B = .16, C = .14, D = .12)
m <- c(A = .40, B = .38, C = .35, D = .32)
fit <- antitrust::calibrate("logit", "bertrand", prices = p, shares = s,
  margins = m, ownerPre = c(A = "X", B = "Y", C = "Z", D = "W"),
  labels = names(p), insideSize = 1000)
ownership <- antitrust::counterfactual(ownership = c(B = "X"))
savings <- antitrust::counterfactual(costs = c(A = -.02, B = -.01, C = 0, D = 0))
duty <- trade::counterfactual(duty = c(A = .03, B = .07, C = .11, D = .05))
root <- antitrust::simulate(fit, ownership, return_path = TRUE)
stopifnot(inherits(root, "CounterfactualPath"), identical(seq_along(root@steps), 1L))
branch <- antitrust::branch_path(root, from = 1L)
saved <- antitrust::simulate(branch, savings)
standalone <- antitrust::market_at(saved, 2L)
close_to(antitrust::calcPrices(standalone@model, pre = FALSE),
         antitrust::calcPrices(antitrust::final_result(saved), pre = FALSE))
stopifnot(identical(standalone@model@ownerPost,
                    antitrust::final_result(saved)@ownerPost))
assert_path(saved)

# Uniform tariffs and costs apply to every product in a trade game.
for (change in list(antitrust::counterfactual(duty = .05),
                    antitrust::counterfactual(tariff = .05),
                    antitrust::counterfactual(costs = -.01))) {
  uniform <- antitrust::simulate(trade::as_trade_fit(fit), change, return_path = TRUE)
  assert_path(uniform)
}

# Promotion before and after savings must give the same final equilibrium.
early_proposal <- antitrust::add_step(savings, step = duty)
early <- antitrust::simulate(trade::as_trade_fit(root, route = "accounting"),
  early_proposal, return_path = TRUE)
late_prefix <- antitrust::simulate(root, savings)
late <- antitrust::simulate(trade::as_trade_fit(late_prefix, route = "accounting"),
  duty, return_path = TRUE)
stopifnot(identical(seq_along(late@steps), 1:3), identical(seq_along(early@steps), 1:3))
close_to(antitrust::calcPrices(antitrust::final_result(late), pre = FALSE),
         antitrust::calcPrices(antitrust::final_result(early), pre = FALSE))
stopifnot(identical(antitrust::final_result(late)@model@ownerPost,
                    antitrust::final_result(early)@model@ownerPost))
assert_path(late)
assert_path(early)
# A branch before the policy boundary is an ordinary merger again.
ordinary <- antitrust::branch_path(late, 1L)
close_to(antitrust::calcPrices(antitrust::simulate(ordinary, savings)),
         antitrust::calcPrices(saved))
# Subsequent acquisitions must use the firms on the realized market.
another <- antitrust::counterfactual(ownership = c(C = "X"))
again <- antitrust::simulate(late, another)
stopifnot(identical(antitrust::final_result(again)@tariff_state$ownerPost, c("X", "X", "X", "W")))
assert_path(again)

# Persist and restore the complete history, including promoted trade state.
roundtrip_file <- tempfile(fileext = ".rds")
saveRDS(late, roundtrip_file)
restored <- readRDS(roundtrip_file)
stopifnot(identical(seq_along(restored@steps), seq_along(late@steps)))
assert_path(restored)
# In a clean process the saved provenance must load the right S4 methods.
command <- paste0("z <- readRDS(", deparse(roundtrip_file), "); ",
  "next_path <- antitrust::simulate(z, antitrust::counterfactual(ownership = c(C = 'X'))); ",
  "stopifnot(isTRUE(antitrust::transition_ok(next_path))); ",
  "saveRDS(antitrust::calcPrices(next_path), ", deparse(roundtrip_file), ")")
stopifnot(system2(file.path(R.home("bin"), "Rscript"),
                  c("--vanilla", "-e", shQuote(command))) == 0L)
close_to(readRDS(roundtrip_file), antitrust::calcPrices(again))
unlink(roundtrip_file)

# Base-R branches over named alternative savings remain independent.
alternatives <- list(small = c(A = -.01, B = -.01, C = 0, D = 0),
                     large = c(A = -.03, B = -.02, C = 0, D = 0))
branches <- lapply(alternatives, function(change)
  antitrust::simulate(antitrust::branch_path(root, from = 1L),
    antitrust::counterfactual(costs = change)))
levels <- antitrust::compare(branches, reference = "final", outcomes = "price", market = FALSE)
stopifnot(identical(unique(levels$object), names(branches)), all(levels$step == 2L))
stopifnot(length(branches) == 2L,
  !isTRUE(all.equal(antitrust::calcPrices(antitrust::final_result(branches$small), pre = FALSE),
                    antitrust::calcPrices(antitrust::final_result(branches$large), pre = FALSE))))
# Native CoreFringe role changes and duty accounting survive promotion, and
# exited products remain in the full product roster with zero activity.
core_fit <- coordination::core_fringe(p, s, m, ownerPre = c("X", "Y", "Z", "W"),
  corePre = "X", labels = names(p), insideSize = 1000)
core_path <- antitrust::simulate(core_fit, antitrust::counterfactual(core = c("X", "Y")),
  return_path = TRUE)
core_trade <- trade::as_trade_fit(core_path, route = "accounting")
core_changed <- antitrust::simulate(core_trade,
  trade::counterfactual(core = c("Y", "Z"), duty = c(A = .02, B = .04, C = .06, D = .08)),
  return_path = TRUE)
core_exit <- antitrust::simulate(core_trade,
  trade::counterfactual(exit = "D", duty = c(A = .02, B = .04, C = .06, D = .08)),
  return_path = TRUE)
stopifnot(identical(seq_along(core_changed@steps), c(1L, 2L)),
  identical(seq_along(core_exit@steps), c(1L, 2L)),
  is.na(antitrust::calcPrices(antitrust::final_result(core_exit), pre = FALSE)["D"]))
assert_path(core_changed)
assert_path(core_exit)
# A product exiting before promotion stays out under subsequent duties.
exited <- antitrust::simulate(core_path, antitrust::counterfactual(exit = "D"))
after_exit <- antitrust::simulate(trade::as_trade_fit(exited),
  antitrust::counterfactual(duty = c(A = .02, B = .04, C = .06, D = .08)))
stopifnot(is.na(antitrust::calcPrices(after_exit)["D", 4]))
assert_path(after_exit)

# Continue a saved CES debt market without replaying the earlier proposal.
# Independently check that the saving follows the same product on each branch.
debt_fit <- financial::synthetic_market("ces", "cournot", seed = 71)
debt_step <- financial::debt_change(debt = c("2" = .012), label = "refinance")
plan <- antitrust::add_step(debt_step, costs = c("2" = -.10), label = "saving")
antitrust::validate_counterfactual(debt_fit, plan)
debt_path <- antitrust::simulate(debt_fit, plan)
alt <- antitrust::simulate(antitrust::branch_path(debt_path, "refinance"),
    antitrust::counterfactual(costs = c("2" = -.05)))
# The stored outside weight is the CES index at the original reference
# prices, even if the cost change leads to different equilibrium prices.
slopes <- debt_fit@model@slopes
outside <- log(sum(slopes$meanval * slopes$referencePrices^(1 - slopes$gamma)))
# Loading just antitrust must discover the debt method from the saved history.
saveRDS(debt_path, roundtrip_file)
command <- paste0("p <- readRDS(", deparse(roundtrip_file), "); ",
    "stopifnot(isTRUE(antitrust::transition_ok(p, 'saving')))")
stopifnot(system2(file.path(R.home("bin"), "Rscript"),
                  c("--vanilla", "-e", shQuote(command))) == 0L)
unlink(roundtrip_file)
for (scenario in list(debt_path, alt)) {
  assert_path(scenario)
  for (i in 1:2) {
    state <- antitrust::market_at(scenario, i)@model
    close_to(state@debtPre[2], .012)
    close_to(state@shareOutParm, debt_fit@model@shareOutParm)
    close_to(state@slopes$logOutside, outside)
  }
}
restored <- antitrust::market_at(debt_path, "refinance")
resumed <- antitrust::simulate(restored, antitrust::counterfactual(costs = c("2" = -.05)))
close_to(antitrust::calcPrices(resumed, FALSE), antitrust::calcPrices(antitrust::market_at(alt, 2)))
cost <- antitrust::calcMC(debt_fit)
stopifnot(identical(names(cost), paste(1:4, 1:4, 1, sep = ":")))
close_to(antitrust::calcMC(antitrust::market_at(debt_path, "saving")), cost * c(1, .9, 1, 1))
close_to(antitrust::calcMC(antitrust::market_at(alt, 2)), cost * c(1, .95, 1, 1))
assert_path(late)

# A correct optimum can still be for the wrong intervention.
misrecorded <- saved
misrecorded@steps[[2]]@changes$costs["B"] <- -.05
equilibrium <- antitrust::checkEquilibrium(misrecorded, level = "full")
stopifnot(isTRUE(antitrust::transition_ok(misrecorded, 1)),
          identical(antitrust::transition_ok(misrecorded), FALSE))
audit <- antitrust::transition_ok(misrecorded, 2, details = TRUE)
stopifnot(nrow(equilibrium) > 0L, all(equilibrium$status == "pass"),
          any(audit$check == "physical_cost" & audit$entity == "B" & audit$status == "fail"))
cat("PASS: retained histories, branching, trade promotion, core roles and debt accounting\n")
