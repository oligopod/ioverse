# Working in ioverse

Start from `main` and preserve unrelated work. This repository owns the
installer, integration tests, formal proofs and coordinated release tooling.
Keep package code in its owning repository. Run affected checks from the
repository root. For installer or dependency-verifier changes, run the
quick checks.

```sh
Rscript --vanilla tests/test-install-ioverse.R
Rscript --vanilla tests/test-install-local.R
Rscript --vanilla tests/test-verifier.R
```

For cohort metadata or cross-package changes, see the [local integration
commands](ci/README.md#local-integration) and [economic checks](ci/README.md#numerical-checks).
For release tooling, run `python3 -B -m unittest discover -s ci/release`.

## Shared ioverse practices

### Issues and review

- Use [oligopod/ioverse issues](https://github.com/oligopod/ioverse/issues)
  for cross-package work, unresolved model limitations and decisions that
  future maintainers will need. Search first. Link the affected repositories,
  reproducer or evidence, decision rationale and completion criteria.
  Record the resolving commit and checks on the issue.
- Routine documentation, maintenance and straightforward fixes may go
  directly to the maintained branch. For substantive changes to equilibrium
  solvers, welfare calculations, estimation, mathematical derivations or
  shared APIs, use a short-lived branch and a pull request, even for a
  small diff. Link related issues with the full repository and issue number.
- Before merging those changes, have an independent AI reviewer examine
  the diff, assumptions, equations, edge cases and downstream effects.
  Ask for an independent calculation or counterexample where feasible.
  Record findings, responses and test evidence in the pull request.
  Resolve material findings and verify relevant checks before merging.

### Requirements for every new model

- **Inheritance.** Inspect existing model classes in the package and its
  dependencies, including `antitrust`. Inherit from the closest compatible
  class and override methods where the economics differ. If no class fits,
  name the closest candidate in the model documentation and explain which
  assumption or data requirement rules it out.
- **Operations.** Check the shared API and comparable models in the package.
  Implement or inherit every applicable operation, including entry, exit,
  quality or mean-value changes, product combinations, mergers and other
  ownership changes, cost and capacity changes, and combined and sequential
  counterfactuals. Cover fitting, simulation, equilibrium checks, standard
  results, welfare and comparisons. Include all applicable package-specific
  operations, such as tariffs, quotas and policy accounting in `trade`.
- **Coercion in both directions.** For every other model in the package,
  assess new-to-existing and existing-to-new conversions separately.
  Implement each economically valid direction through the package's public
  API. Reuse `model_transition()` and `respecify()` where applicable. Require
  any additional inputs explicitly. Document what each conversion preserves,
  recomputes or discards. Never silently recalibrate.
  Conversions between two existing models are exempt from these requirements
  unless the user explicitly requests them. Editing an existing model does
  not make it a new model.
- **Verification.** Test public calls on small markets, including inherited
  methods and both conversion directions. Check economic outcomes and
  preserved quantities. Test round trips where conversion is lossless.
  Document why any operation or direction is infeasible and test that
  unsupported requests fail clearly. Report the parent choice, operation
  coverage, conversion directions, exceptions and test results in the PR
  or final report. Flag any feasible but missing capability as unfinished.
- **Lean verification.** For every new model, check whether existing Lean
  theorems cover its key mathematical claims under the model's assumptions.
  Cite applicable theorems and explain why they apply. Add or extend proofs
  in `oligopod/ioverse` for uncovered results the model relies on, such as
  equilibrium margin conditions, welfare identities or conversion invariants.
  Pair each result with an independent numerical check of the R implementation.
  For new or changed proofs, update `lean/Audit.lean` and `lean/Evidence.md`
  as needed and run `bash check.sh` from `lean/`. Report what was proved,
  what remains unverified and, if no new proof is needed, why.

### Scientific checks

- Add a permanent regression test for every confirmed economic bug.
  Reproduce the failure before the fix and demonstrate the corrected
  result against an independent identity, benchmark or invariant. Put
  package-specific tests in the owning repository and cross-package
  scenarios in ioverse. Report what ran, including skips and limitations.
- Use low-resource antitrustBayes checks by default. Prefer small fixtures,
  supplied parameters and fixed draws. Match draws by ID across scenarios.
  Reserve Stan compilation, sampling and expensive recovery experiments
  for explicitly requested work or designated extended runs.

### Routine checks and breaking releases

- Run focused tests locally. Use the Linux fast suite for ordinary changes
  and R-universe for platform coverage. Keep extended tests weekly or
  manual.
- Use dependency version floors in DESCRIPTION. Avoid routine pin updates
  or commits in unaffected repositories. Check the published version and
  source revision of each changed package.
- Reserve exact release inputs, staged publication and archive snapshots
  for breaking changes that require coordinated updates. Follow the
  [release procedure](https://github.com/oligopod/ioverse/blob/main/ci/release/README.md)
  and verify each upstream stage before promoting dependents. Defer GitHub
  Releases until CRAN publication.
