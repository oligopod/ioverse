# Deterministic checks of antitrustBayes likelihood coordinates. No sampler needed.
local({
  ab <- asNamespace("antitrustBayes")
  near <- function(x, y, tol = 1e-8) {
    stopifnot(all(is.finite(x)), all(is.finite(y)),
              isTRUE(all.equal(unname(x), unname(y), tolerance = tol)))
  }
  jacobian <- function(f, x) {
    h <- 1e-5
    vapply(seq_along(x), function(i) {
      step <- numeric(length(x))
      step[i] <- h
      (f(x + step) - f(x - step)) / (2*h)
    }, numeric(length(x)))
  }

  # The four active Stan kernels must still use these coordinates and target.
  # These guards bind the independent finite differences to the source.
  kernels <- c("logit_supply", "logit_stackelberg", "ces_supply", "ces_stackelberg")
  for (name in kernels) {
    path <- system.file("stan", paste0(name, ".stan"), package = "antitrustBayes",
                        mustWork = TRUE)
    src <- gsub("[[:space:]]+", "", paste(readLines(path, warn = FALSE), collapse = ""))
    for (term in c("log(sigma_b_strat)+0.5*log_inv_logit(log_sigma_share)",
                   "exp(log(sigma_b_strat)+0.5*log_inv_logit(-log_sigma_share))",
                   "target+=log(sigma_b_strat_economic)-log(2.0)-log(sigma_b_strat);"))
      if (!grepl(term, src, fixed = TRUE)) stop("Review scale transformation in ", name)
  }
  scales <- function(x) {
    f <- plogis(x[2])
    c(log(x[1] * sqrt(f)), x[1] * sqrt(1-f))
  }
  for (T in c(.12, 1.7, 4)) for (y in c(-5, 0, 3)) {
    q <- scales(c(T, y))[2]
    near(det(jacobian(scales, c(T, y))), -q/(2*T), 1e-7)
    near(det(jacobian(function(x) scales(c(exp(x[1]), x[2])), c(log(T), y))),
         -q/2, 1e-7)
  }

  # Directly differentiate the five observed responses on a three-good simplex.
  H <- ab$.relative_share_basis(rep(1L, 3))
  for (prep in list(ab$prepare_stan_data, ab$prepare_ces_stan_data)) {
    responses <- function(x) {
      d <- prep(prices = c(1.1, 1.4, 1.7), quantities = c(x[1:2], 1-sum(x[1:2])),
                margins = x[3:5], market = rep(1, 3), year = rep(1, 3), group = 1:3,
                supply_model = 1L, market_side = "output", use_cutoff = FALSE,
                use_rho = TRUE, use_hmt = FALSE, priors = list())
      c(crossprod(H, as.numeric(d$log_shareIn)), d$log_marginNormInv)
    }
    x <- c(.21, .38, .22, .31, .43)
    near(det(jacobian(responses, x)), -1/(sqrt(3)*prod(x)*(1-sum(x[1:2]))), 1e-7)
  }

  # Compare the package's conditional contrast density plus margin densities
  # against one joint normal with an independently constructed covariance.
  # The same three product qualities recur in two periods.
  group <- rep(1:3, 2)
  cell <- rep(1:2, each = 3)
  basis <- qr.Q(qr(outer(cell, 1:2, "==") * 1), complete = TRUE)[, 3:6]
  Z <- diag(3)[group, ]
  x <- c(.2, -.4, .3, .1, .5, -.2)
  y <- c(.5, -.1, .6, .3, -.3, -.2)
  d <- .25
  m <- .35
  for (rho in c(-.84, 0, .65)) for (noise in c(.03, .4))
    for (tau in c(0, .3)) for (obs in list(1:6, c(1, 3, 5))) {
      s <- sqrt(d^2 + noise^2)
      cobs <- rho*d/s
      residual <- x
      residual[obs] <- x[obs] - cobs*s/m*y[obs]
      v <- rep(s^2, 6)
      v[obs] <- s^2*(1-cobs^2)
      likelihood <- function(r) ab$.relative_share_gaussian(
        r, v, group, rep(1L, 3), cell, tau)$log_density +
        sum(dnorm(y[obs], sd = m, log = TRUE))
      A <- diag(s^2, 6) + tau^2 * tcrossprod(Z)
      B <- rho*d*m*diag(6)[, obs, drop = FALSE]
      V <- rbind(cbind(crossprod(basis, A %*% basis), crossprod(basis, B)),
                 cbind(crossprod(B, basis), diag(m^2, length(obs))))
      u <- c(crossprod(basis, x), y[obs])
      expected <- -.5*(length(u)*log(2*pi) + as.numeric(determinant(V)$modulus) +
                        sum(u*solve(V, u)))
      near(likelihood(residual), expected)
      near(likelihood(residual + c(-.7, 1.2)[cell]), expected)
    }
  message("Bayes coordinate Jacobians and 24 joint Gaussian comparisons passed.")
})
