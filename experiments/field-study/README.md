# Oligopod merger field study

**22 of 40 Luna sessions passed the full task.** Luna (`gpt-6-luna`) was the AI model used as the analyst. Each session gave one analyst a merger question and a follow-up about the same case. The central economic comparison was defensible in 28 sessions. Follow-ups repaired two failures and introduced one new failure. The [report](report.md) gives the two outcomes for every case. The [economic findings](findings.md) explain which mistakes changed conclusions and how to reproduce the bargaining defect.

## Recalculate the published results

From the ioverse root, use Python 3.10 or newer. These commands are local and start no model sessions.

```sh
cd experiments/field-study
python3 -B analyze.py
python3 -B test_run.py
```

[analyze.py](analyze.py) reads the reconciled decisions, reconstructs the two stages for every pair, checks the report table and effort totals, and prints transitions, timing, reviewer agreement, replay counts and candidate outcomes. It checks that model coverage assigns every numerical candidate exactly once. The economic judgments are inputs. Reassessing those judgments requires the underlying submissions.

| File | Unit and interpretation |
|---|---|
| [decisions.csv](decisions.csv) | One session and stage. `defensible_clean` fields give the reviewer's two yes/no judgments in that order. A blank adjudicator field means no adjudication. `reconciled` is the primary grade. `core_answer` is the narrower economic assessment. |
| [paired.csv](paired.csv) | One case. A and B are independent replicas. A timeout takes precedence over the number of passes. The simulation basis describes what the supplied inputs support. |
| [by-effort.csv](by-effort.csv) | Counts and medians in minutes. First pass time sums active stages through the first passing answer among sessions that ever passed. Total time includes timeouts. |
| [checkpoints.csv](checkpoints.csv) | Stage manifest hashes and elapsed milliseconds from the initial manifest to follow-up release, measured on the controller. ZIP timestamps lack this precision. |
| [input-table-timing.csv](input-table-timing.csv) | Filename-based screen for earlier fitting. An inline table may be missed. |
| [replays.csv](replays.csv) | Each saved script or fenced block per stage. A zero exit alone cannot verify a numerical claim. |
| [candidate-audit.csv](candidate-audit.csv) | Reconciled classification of each primary candidate row, including exclusions, unverified attempts and draft rows. |
| [model-coverage.csv](model-coverage.csv) | Demand and conduct groups mapped to candidate row numbers for numerical outputs only. |
| [audit-comparison.csv](audit-comparison.csv) | The medium and high reviewer decisions on the same eight submissions at both stages. |

The private protocol and evidence stay outside Git. [archives.csv](archives.csv) lists byte counts and SHA-256 digests for the original brief, the complete reconciled archive and its three nested evidence archives. A custodian can verify both ZIPs without extracting them.

```sh
python3 -B analyze.py --evidence /private/reconciled.zip --protocol /private/oligopod-field-test.zip
```

This also checks the published result columns against the private tables, each stage manifest and its contents, prompt matching, time budgets and timeout labels. Anyone with only the public tables can independently recalculate the counts.

## Historical design

One observation was a fresh analyst answering a merger question and a later follow-up. Earlier pilots were excluded. The full run randomized each 20-case block separately, with at least nine positions between replicas and up to three sessions at a time. Each analyst had a private workspace, the same frozen R installation and official offline documentation. A test analyst first exercised the lab and checked that the archive, other workspaces, follow-ups and reviewer files were inaccessible.

Initial work had 30 minutes. The controller saved each command, console output, documentation opens, files and answer, then checked the manifest before releasing the matching follow-up to the same analyst for 15 minutes. Setup time was excluded. The first 21 assignments used Luna xhigh and the last 19 used medium following a mid-study change. **Effort, replica and run order are confounded.** The design cannot estimate a causal effort effect.

Fresh medium reviewers saw only the matched briefs, advisory check and blinded work. Reviewers assessed identification, feasible alternatives, ownership, economic baseline, units, warnings, reproducibility and whether the answer communicated the requested comparison. A well-supported refusal could pass. For the final score both questions counted, with explicit corrections allowed. A missing answer at the deadline was a timeout. A second independent reviewer assessed disputed cases, suspected defects and a random fifth of primary passes, rounded up. A separate high-effort audit sampled eight distinct cases uniformly and one replica per case without screening on outcome. Independent replays and economic reconciliation after unblinding produced the published grades.

## Reproduce the economic checks

The [version manifest](freeze.csv) records the original source revisions.
At the time of integration, GitHub could not resolve the recorded revisions
for `antitrust`, `trade`, `vertical` or the `ioverse` guide. Exact historical
replay requires those sources or the original frozen environment, along
with the private evidence listed in [archives.csv](archives.csv). The public
score calculations above require neither. Keep the recorded versions and
results intact when comparing a later build.

Use R 4.6.2 and a separate installed library built from [freeze.csv](freeze.csv). Verify `find.package()` and `packageVersion()` against that library before interpreting differences. These examples use bundled data. Run each in its own process from this directory.

```sh
export R_LIBS=/private/freeze/lib
Rscript --vanilla reproducers/bargaining.R
Rscript --vanilla reproducers/starts.R
Rscript --vanilla reproducers/missing-margins.R
Rscript --vanilla reproducers/checks.R
Rscript --vanilla reproducers/screens.R
Rscript --vanilla reproducers/reference.R
Rscript --vanilla reproducers/test-pooling.R
```

The final command **should fail on vertical 0.3.1.9007** because a formerly internal contract keeps its override. Repeat the first and last commands with the corrected library listed in [findings.md](findings.md). Both routes should agree and the test should pass. Several sensitivity examples intentionally surface warnings or nonfinite outputs. Examine the economic checks before using any magnitude.

## Run a new study manually

[run.py](run.py) is a portable adaptation of the controller. It uses one lane and one selected analyst effort throughout. The historical switch was an operational decision. A new study draws a fresh order and can produce different answers. The original instructions, follow-ups and advisory checks require the private protocol. A new ZIP can use the same structure.

1. Supply `README.md` with a `## Scoring` section, `initial/01.txt` and `follow-up/01.txt` through the last case, and a tab-separated `reviewer/tasks.tsv` with `case` and `reviewer_key` columns in case order. Each case name must occur in its initial brief. Keep the ZIP private. Use the dry run below to validate the mapping.
2. Use a dedicated Linux x86-64 host with Bubblewrap, libseccomp, resource limits and the system R paths in [field_review.py](../../tools/field_review.py). Supply a trusted, immutable freeze with real directories `bin` (R, Rscript, Bash and audited shell utilities), `lib` (installed packages and dependencies), and `docs`. Include `docs/case-studies.md`, `docs/ioverse/README.md` and each package's README.md, help/*.txt, examples/*.R and vignettes/*.Rmd. Export help and examples from the frozen packages and copy official articles at the recorded commits. Exclude solutions, study materials, repositories and tests. Keep private inputs and evidence outside all mounts and use a fresh output directory on a private filesystem.
3. Review [preflight.R](preflight.R) before changing the freeze. It checks all seven versions and selected offline services. The historical controller fingerprint including system R was `f4fd8b133b2e0275155ed7a59295a46b2c94804804b2a3a6ed5e70906af8b374`. Rebuilds can have different fingerprints. The runner records the actual fingerprint and checks for changes across phases. Inspect the contents independently before the run.
4. Live execution requires authorized model access and a compatible Codex app-server supporting the isolated dynamic tool settings in [transport.py](transport.py). Only the trusted controller communicates with the service. The agent gets a single offline lab tool. Preflight uses that tool with the real archive path and private canaries. Stop if any resource is exposed. Only use approved study materials with the model service.

```sh
python3 -B run.py /private/oligopod-field-test.zip
# The following command starts paid model sessions, including reviews.
python3 -B run.py /private/oligopod-field-test.zip --live --audit \
  --freeze /private/freeze --output /private/new-study --model gpt-6-luna --effort xhigh
```

The controller retains its private schedule and stage manifests, reruns saved and inline R separately at `/work`, and collects blinded verdicts and candidate tables. Malformed reviews are retained and retried once with a fresh reviewer. Any rejected primary record also goes to adjudication. Inspect `pending.json` for missing reviews. Interrupted runs retain evidence and require manual recovery. Never rerun completed analysts merely to replace a review.

Before assigning scores, check every material claim against the clean reruns and an independent identity where possible. Resolve remaining disputes, record the original and corrected decisions separately and preserve the timing and any failed attempts. Use the published CSV schemas for the new study in a separate directory. The bundled analysis validates this particular 20-case report. For stricter pre-fit inventories, named claim checks or prediction holdouts, use the [submission and replay controls](../../tools/field-review.md) and document the protocol change.

Keep all raw logs, transcripts, reviewer keys, rendered documents and frozen installations outside version control. Run these experiments manually. No CI job invokes a model.
