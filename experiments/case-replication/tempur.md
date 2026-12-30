# Tempur Sealy and Mattress Firm

**A higher wholesale price can accompany a lower retail price.** The exhibit follows the same Tempur Sealy (TS) mattress at the competing retailer, Other. Both suppliers retain access to both stores. The results concern one product and one outlet. They cannot establish market-wide harm or reproduce the expert's foreclosure scenarios.

## Evidence and assumptions

The [case record](https://www.govinfo.gov/content/pkg/USCOURTS-txsd-4_24-cv-02508/pdf/USCOURTS-txsd-4_24-cv-02508-1.pdf) (Document 515, pp. 92–93, exhibits 5976 and 5977) supplies the breakdown used by [vertical](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/CaseData.R). The input shares of US units priced at least $2,000 are 16.3% TS plus private labels at Mattress Firm (MF), 8.8% third parties there and 74.9% elsewhere. The script checks the three bundled values before simulation.

Group private labels with TS, other suppliers together, and all other outlets into one retailer. Assume 20% outside share, $3,000 retail and $1,500 wholesale prices, a $450 supplier margin target and price coefficient −0.002. The **mix** is the fraction of Other's sales attributed to TS. Retailer nests with scale σ below one allow stronger within-store substitution. Neither mix nor σ is estimated here. Refit each scenario to the baseline shares and margins.

## Negotiated contracts

| TS mix at Other | Flat Logit wholesale | Flat Logit retail | Retail at σ = 0.40 | Retail zero near σ |
|---|---:|---:|---:|---:|
| 25% | +9.04% | +1.97% | −1.59% | 0.6580 |
| 40% | +9.72% | +2.30% | −1.23% | 0.6020 |
| 55% | +10.69% | +2.78% | −0.59% | 0.5031 |

Each supplier shares a bargaining weight across stores in this table. Wholesale prices rose at every tested point. At 40% mix and σ = 0.58 the wholesale price rises $81.55, but Other's retail margin falls $85.50. Its retail price therefore falls $3.95 (−0.13%). The largest baseline supplier margin miss is $37.48. With separate bargaining weights per pair, the $450 margin targets fit exactly, the retail zero moves to 0.5574 and retail rises 0.12% at σ = 0.58. The sign is sensitive even with the same demand inputs. The margins themselves are assumed. Matching them does not select the better empirical model.

## Fixed contracts

At 40% mix and flat Logit, holding all wholesale quotes fixed gives **+1.07%** retail under divisional pricing and **−1.71%** under consolidation. Both include upstream profit on TS sales through Other. Divisional pricing charges MF the internal transfer. Consolidation cancels it, lowering the effective cost of TS at MF and increasing competition for Other. The script handles the expected divisional warning for that internal link only. Choosing between these scenarios requires evidence on contract adjustment and internal incentives.

## Independent check

[tempur.R](tempur.R) removes one contract at a time and recomputes choice probabilities at unchanged remaining prices. Each party's agreement gain sums the lost profits across its portfolio, allowing for diversion. Before integration, the slope from regressing supplier gains on retailer gains through the origin within each pool gives the bargaining odds. Solve the implied supplier margins before recovering costs.

After integration, solve three external gain equations and two common retail markup equations. Each store's effective markup times one minus its share equals $500, plus TS's external upstream profit per potential customer for MF. The internal transfer equals production cost under negotiation. The independent solver checks residuals and positive negotiated gains. It receives no package estimates.

The script compares all four links' prices and costs within $0.001 and shares within 0.0000001, checks package stationarity, and tests each retail crossing at σ ± 0.001. [tempur.csv](tempur.csv) records these scenarios. Each bracket locates one zero. The calculations do not establish uniqueness or global optimality.

[Run the tempurSealy example](https://oligopod.github.io/vertical/reference/tempurSealy.html)
