# Different rates and balances make equal weights and pooled baskets detectable.
bank <- rep(c("A", "B", "C"), each = 2)
inputs <- list(
  bank_id = bank, group_id = bank, market_id = rep(c("East", "West"), 3),
  s_cond_L = c(.50, .30, .20, .35, .30, .35),
  s_cond_D = c(.20, .35, .55, .25, .25, .40),
  market_size_L = rep(c(130, 80), 3), market_size_D = rep(c(95, 140), 3),
  r_L = rep(c(.049, .061, .052), each = 2),
  r_D = rep(c(.023, .015, .021), each = 2), r_f = rep(.03, 6),
  W_L = matrix(0, 6, 0), W_D = matrix(0, 6, 0),
  H_out_L = matrix(1, 6, 1), H_out_D = matrix(1, 6, 1),
  out_iv_L = rep(0, 6), out_iv_D = rep(0, 6), market_state_region_id = rep(1L, 6),
  Z_psi = matrix(1, 3, 1), assets = c(A = 160, B = 110, C = 195),
  liquid_assets = c(A = 5, B = 4, C = 6), liquidity_pressure = c(A = 6, B = 3, C = 5),
  balance_scale = 1e9
)
parameters <- c(
  alpha_bar_L = log(60), alpha_bar_D = log(60), sigma_alpha_state_L = 0, sigma_alpha_state_D = 0,
  `alpha_state_raw_L[1]` = 0, `alpha_state_raw_D[1]` = 0,
  `theta_out_L[1]` = 0, `theta_out_D[1]` = 0, alpha_out_L = -1.7, alpha_out_D = -1.7,
  log_phi_bar_L = log(15), log_phi_bar_D = log(15), gamma_kappa = -6
)

fit <- antitrust::specify_model(financial::model_spec("bank"), parameters = parameters, data = inputs)
result <- antitrust::simulate(fit, pair = c("A", "B"), min_volume = 0)
rates <- financial::financial_results(result)$draws$rates
checks <- antitrust::checkEquilibrium(result)
stopifnot(nrow(checks) == 2L, all(checks$status == "pass"),
          nrow(rates) == 4L, setequal(rates$Instrument, c("Loans", "Deposits")))

for (index in c("laspeyres", "paasche")) {
  x <- antitrust::compare(result, outcomes = c("price", "quantity"),
                          reference = "initial", index = index)
  stopifnot(nrow(x) == 4L, all(x$status == "ok"))
  for (market in c("Loans", "Deposits")) {
    r <- rates[rates$Instrument == market, ]
    observed <- if (market == "Loans") c(4.9, 6.1) else c(2.3, 1.5)
    stopifnot(isTRUE(all.equal(sort(r$Pre_Rate), sort(observed))))
    p <- x[x$market == market & x$outcome == "price", ]
    q <- x[x$market == market & x$outcome == "quantity", ]
    weights <- if (index == "laspeyres") r$Pre_Volume_B else r$Full_Volume_B
    stopifnot(nrow(r) == 2L, nrow(p) == 1L, nrow(q) == 1L,
              p$unit == "rate (%)", q$unit == "billions",
              abs(diff(weights)) > 1e-6, abs(diff(r$Pre_Rate)) > 1e-6,
              isTRUE(all.equal(p$pre, weighted.mean(r$Pre_Rate, weights))),
              isTRUE(all.equal(p$post, weighted.mean(r$Full_Rate, weights))),
              isTRUE(all.equal(q$pre, sum(r$Pre_Volume_B))),
              isTRUE(all.equal(q$post, sum(r$Full_Volume_B))))
  }
}
cat("PASS: separate loan and deposit rates, balances and price indices\n")
