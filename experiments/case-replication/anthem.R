source("experiments/case-replication/check.R")
d <- antitrust::anthemCigna
stopifnot(identical(d$product, c("Anthem", "Cigna", "Others")),
          max(abs(d$shares - c(.389984, .109928, .500087))) < 1e-10)
s <- d$shares / sum(d$shares)
joint <- sum(s[1:2])
within <- s[1:2] / joint
observed <- unname(attr(d, "winAfterLoss")[c("CignaAfterAnthem", "AnthemAfterCigna")])
stopifnot(joint < 1, all(s > 0), all(observed == c(.18, .61)))

# With one bidder removed the remaining bidder competes with the outside group.
# The increase in its win probability is divided by the removed bidder's share.
diversion <- function(theta) {
  remaining <- joint * rev(within)^theta
  (remaining / (remaining + s[3]) - rev(s[1:2])) / s[1:2]
}
fit <- function(i, target) uniroot(function(t) diversion(t)[i] - target,
                                    c(.01, 1), tol = 1e-12)$root
# Integrate the chance of winning after subtracting x from one bidder's
# score or both scores. Rent equals the area under that survival curve.
rent <- function(theta, members) {
  win <- function(x) {
    mass <- sum(within[members]) * exp(-x / theta)
    total <- mass + sum(within[-members])
    nest <- joint * total^theta
    (mass / total) * nest / (nest + s[3])
  }
  integrate(win, 0, 60, rel.tol = 1e-11)$value
}
run <- function(label, theta) {
  before <- c(rent(theta, 1), rent(theta, 2))
  after <- rent(theta, 1:2)
  stopifnot(max(abs(before + log1p(-joint * (1 - rev(within)^theta)))) < 1e-10,
            abs(after + log1p(-joint)) < 1e-10)
  div <- diversion(theta)
  data.frame(scenario = label, theta, cigna_after_anthem = div[1],
             anthem_after_cigna = div[2], anthem_rent = before[1], cigna_rent = before[2],
             merged_rent = after, profit_gain_pct = 100 * (after / sum(before) - 1))
}
# Rounded 18% is just below the minimum for theta <= 1. Use the top of
# the rounding interval as the most favorable case for stronger nesting.
results <- rbind(run("flat", 1), run("paper", attr(d, "theta")),
                 run("target_61", fit(2, observed[2])),
                 run("target_60.5", fit(2, .605)), run("target_61.5", fit(2, .615)),
                 run("target_18.5", fit(1, .185)))
stopifnot(all(round(results$profit_gain_pct[1:2]) == c(13, 46)),
          results$cigna_after_anthem[1] > .18,
          results$anthem_after_cigna[6] < .605,
          results$cigna_after_anthem[4] > .185)

# Footnote 5. Use printed locations and scale, independently of the rounded shares.
eta <- c(0, -43.5381, 8.55551)
beta <- .0201346
theta <- .692285
z <- exp(beta * eta[1:2] / theta)
denominator <- sum(z)^theta + exp(beta * eta[3])
win <- z / sum(z) * sum(z)^theta / denominator
runner <- (plogis(beta * (rev(eta[1:2]) - eta[3])) - rev(win)) / win
unconditional <- log(denominator / sum(exp(beta * eta[2:3]))) / beta
conditional <- unconditional / win[1]
stopifnot(max(abs(win - s[1:2])) < 1e-6, max(abs(runner - diversion(theta))) < 2e-6,
          abs(runner[2] - .61) < 1e-5, abs(conditional - 50) < .01,
          d$dollarMargin[1] == 24.5)
message(sprintf("Anthem rent at printed scale: $%.2f per auction, $%.2f per win",
                unconditional, conditional))

# A change in scale holds beta * eta fixed. Compare the printed parameters,
# a margin conditional on winning and the same dollar target per auction.
scale_case <- function(b) {
  location <- eta * (beta / b)
  stopifnot(max(abs(location*b - eta*beta)) < 1e-12)
  gross <- function(j) log(sum(exp(b * location[j] / theta))^theta + exp(b * location[3]))
  pre <- (gross(1:2) - c(gross(2), gross(1))) / b
  post <- (gross(1:2) - b*location[3]) / b
  c(per_auction = pre[1], per_win = pre[1]/win[1], beta = b, gain_pct = 100*(post/sum(pre)-1),
    gain_usd_per_auction = post-sum(pre))
}
target <- d$dollarMargin[1]
scales <- rbind(printed = scale_case(beta),
                per_win = scale_case(beta * conditional/target),
                per_auction = scale_case(beta * unconditional/target))
stopifnot(abs(scales[2, "per_win"]-target) < 1e-8,
          abs(scales[3, "per_auction"]-target) < 1e-8,
          max(abs(scales[, "gain_pct"] - results$profit_gain_pct[2])) < .001)
print(scales)
check_case(results, "anthem", 1e-7)
