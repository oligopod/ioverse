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
  manual. Maintain existing Lean proofs without expanding their scope.
- Use dependency version floors in DESCRIPTION. Avoid routine pin updates
  or commits in unaffected repositories. Check the published version and
  source revision of each changed package.
- Reserve exact release inputs, staged publication and archive snapshots
  for breaking changes that require coordinated updates. Follow the
  [release procedure](https://github.com/oligopod/ioverse/blob/main/ci/release/README.md)
  and verify each upstream stage before promoting dependents. Defer GitHub
  Releases until CRAN publication.
