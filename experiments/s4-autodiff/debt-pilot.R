# Run from the experiment directory.
suppressPackageStartupMessages(library(financial))
source("s4-engine.R")
source("verify.R")
models <- list(
    ces = list(demand = new("ADCES"), parameters = list(gamma = 4, meanval = c(1, 1.2, 1.3))),
    logit = list(demand = new("ADLogit"), parameters = list(alpha = -1, meanval = c(0, .2, .4)))
)
pilot <- function(demand, debt, conduct) {
    model <- models[[demand]]
    # The package supplies the synthetic observations and comparison values only.
    spec <- financial::model_spec("debt", demand, conduct)
    owner <- LETTERS[1:3]
    merged <- c("A", "A", "C")
    budget <- 10
    truth <- antitrust::specify_model(spec,
        parameters = c(model$parameters, list(shareOutParm = c(2, 3))),
        prices = c(5, 5.3, 5.5), mcPre = c(3, 3.2, 3.3), ownerPre = owner,
        productID = letters[1:3], debtPre = debt, mktSize = budget)
    base <- unname(calcPrices(truth))
    shares <- unname(calcShares(truth, revenue = usesRevenue(model$demand), insideOnly = TRUE))
    g <- new("ADGame", demand = model$demand, supply = new("ADSupply", conduct = new(if (conduct == "cournot")
        "ADCournot" else "ADBertrand"), finance = if (any(debt > 0)) new("ADDebt", amount = debt)
        else new("ADNoDebt"), owners = owner), base = base, shares = shares, budget = budget)
    reference <- antitrust::simulate(truth, ownerPost = merged)
    data <- financial_results(reference)
    known <- setNames(c(3, 3.2, 3.3, model$parameters[[1]]), schema(g))
    cat(demand, conduct, sum(debt), "\n")
    post <- g
    post@supply@owners <- merged
    for (stage in c("pre", "post")) {
        fit <- play(if (stage == "pre") g else post, known)
        verify(fit$foc, fit$x, if (stage == "pre") owner else merged)
        risk <- data$uncertainty_delta[[paste0("default_prob_", stage)]]
        errors <- c(price = max(abs(fit$prices - data$prices[[stage]])),
                    quantity = max(abs(fit$quantities - data$quantities[[stage]])),
                    default = max(abs(fit$risk - risk[names(fit$risk)])))
        print(errors)
        stopifnot(max(errors) < 1e-6)
    }
    action <- if (conduct == "cournot") data$quantities$pre else base
    initial <- setNames(c(base * .65, if (demand == "ces") 3 else -.8), schema(g))
    cal <- calibration(g, action, initial, schema(g), c(calcMargins(truth)[1], NA, NA), observed_prices = base)
    theta <- cal$fit()
    stopifnot(max(abs(theta - known)) < 1e-6,
              max(abs(play(post, theta)$prices - data$prices$post)) < 1e-6,
              calibration(g, action, initial, schema(g), rep(NA_real_, 3))$rank(theta) == 3)
}

for (conduct in c("bertrand", "cournot")) for (demand in names(models)) {
    pilot(demand, numeric(3), conduct)
    pilot(demand, c(.1, .2, .1), conduct)
}
