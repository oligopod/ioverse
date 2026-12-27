# Check the Lean identities against vertical at trial prices, away from an
# optimum. The DAG has a bypass, shared quotes and two cross-tier owners.
library(vertical)
dag <- fake_network(igraph::graph_from_literal(ore -+ mill -+ store, ore -+ store),
  n_firms = 2L, seed = 42,
  ownerPre = list(ore = c("A", "B"), mill = c("B", "C"), store = c("C", "D")))
A <- matrix(c(.15, .20, .25, .10), 2L, dimnames = list(c("a","b"), c("a","b")))
cycle <- fake_economy(A, n_firms = 2L, seed = 11)

check <- function(spec) {
  spec$edges$tariff <- rep_len(c(.05, .08, 0), nrow(spec$edges))
  spec$edges$duty <- rep_len(c(.02, .06), nrow(spec$edges))
  game <- vertical:::.sc_game(vertical:::.sc_rebuild(spec))
  z <- game$start * 1.03
  s <- game$evaluate(z)
  keys <- names(s$quantities)
  e <- spec$edges[match(names(s$flows), spec$edges$id), ]
  j <- match(e$output, keys)
  i <- match(e$input, keys)
  stopifnot(all(s$quantities > 0), !anyNA(c(i, j)))
  h <- function(state) state$flows / state$quantities[j]
  # Assemble the simultaneous equations independently of the clearing order.
  aggregate_edges <- function(v) {
    M <- matrix(0, length(keys), length(keys))
    for (k in seq_along(v)) M[i[k], j[k]] <- M[i[k], j[k]] + v[k]
    M
  }
  B <- diag(length(keys)) - aggregate_edges(h(s))
  errors <- c(balance = max(abs(solve(B, s$final) - s$quantities)),
              output = 0, shipments = 0, profit = 0)
  for (k in seq_along(z)) {
    d <- numeric(length(z))
    d[k] <- 1e-5
    up <- game$evaluate(z + d)
    down <- game$evaluate(z - d)
    slope <- function(a, b) (a - b) / (2 * d[k])
    dh <- slope(h(up), h(down))
    dy <- slope(up$final, down$final)
    dq <- drop(solve(B, dy + aggregate_edges(dh) %*% s$quantities))
    dx <- dh * s$quantities[j] + h(s) * dq[j]
    dp <- slope(up$profits, down$profits)[[game$owner[k]]]
    errors <- pmax(errors, c(0, max(abs(dq - s$dq[, k])),
                             max(abs(dx - s$dx[, k])), abs(dp - s$gradient[k])))
  }
  stopifnot(all(is.finite(errors)), max(errors) < 1e-5)
  errors
}
print(rbind(dag = check(dag), cycle = check(cycle)))
