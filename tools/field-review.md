# Blinded submission and replay checks

Run `python3 -B tools/field_review.py` from the ioverse root on a Linux controller
with Python 3.10+, Bubblewrap and libseccomp. This tool handles evidence and
replay. The study controller assigns sessions, limits time and controls access.
Use one private directory per random session ID. Keep it inaccessible to the
analyst, including its `.receipts` directory. The controller and its storage
are trusted. Never mount another submission, the reviewer key or the study
archive in an analyst session.

## Collect evidence

Use a separate staging directory for each checkpoint. Pause the analyst
while sealing. Record console output, code attempts and documentation use in
the private controller log. Before enabling fitting, require a completed
`inventory.csv` with one line per model using the following header.

```csv
candidate,inputs,assumptions,identification,decision
```

Use explicit reasons for exclusions. Require an updated inventory before
adding a candidate. The controller must gate access to R or record that
pre-fit ordering is unverified. File timestamps alone cannot prove it.
For a genuine holdout, prepare the restricted environment before work starts.
Exclude held-out values from the data, installed package resources, examples,
help and documentation. Verify this independently. If they are accessible,
classify the exercise as an in-sample comparison.

Give private release files the names `private/follow-up` and `private/holdout`
inside the session directory. Each release destination must be new. Skip
prediction and holdout commands for tasks without a holdout.

```bash
tool=tools/field_review.py
run=/private/study/random-id
python3 -B "$tool" seal inventory "$run/inventory" inventory
python3 -B "$tool" seal prediction "$run/prediction" prediction
python3 -B "$tool" release "$run/prediction" "$run/private/holdout" work/holdout holdout
python3 -B "$tool" seal initial "$run/initial" initial --prior "$run/inventory"
python3 -B "$tool" release "$run/initial" "$run/private/follow-up" work/follow-up follow-up
python3 -B "$tool" seal revision "$run/revision" revision --prior "$run/initial"
```

Include `answer.md`, scripts and all companion files in each submission.
Use `prediction.csv` for the prediction checkpoint. Prediction and script
output `results.csv` use `metric,value,units,baseline`. Name metrics uniquely
within each unit and baseline. Include the scenario, product or market,
and weighting convention in the metric or baseline as applicable.

For numerical claims add `claims.csv` as below. The tolerance is absolute
in the declared units and should reflect the stated rounding precision.
The reviewer must check the tolerances and coverage against the actual answer.
A justified refusal may omit numerical claims.

```csv
script,metric,value,units,baseline,tolerance
analysis.R,market payment,1.25,USD per unit,premerger,0.005
```

## Reproduce and review

Set `freeze` to the approved offline bundle containing `bin` (including Rscript),
`lib` and `docs`. Verify the R installation and package versions on the same
host before use. The runner uses the host's system R files and the bundle's
read-only libraries and docs. Supply only trusted frozen resources. Run
under the study's resource limits. Network creation is denied by seccomp.
There is no fallback to running an analyst script directly on the host.

```bash
python3 -B "$tool" replay "$run/initial" "$freeze" "$run/replay-1"
python3 -B "$tool" replay "$run/revision" "$freeze" "$run/replay-2"
python3 -B "$tool" seal review "$run/review-1" review --prior "$run/revision"
```

Each saved R file and fenced R example (`inline-1.R`, `inline-2.R`, etc.)
runs with `Rscript --vanilla` in a fresh copy at `/work`. Only new output
counts. Inspect `replay.json`, individual logs and output tables. A nonzero
tool exit flags missing evidence, unclaimed scripts, mismatches, failures
or timeouts for review. Distinguish exploratory failures from claimed results.
A match checks reproducibility only. Inspect assumptions, convergence,
code producing the estimate and an independent economic identity.

Use the blinded study's `verdict.csv` and `candidates.csv` headers defined
in the tool. Keep one verdict per submitted stage, include rejected models
and preserve timeouts separately. Give reviewers only blinded copies.
For disputed decisions, suspected defects and sampled passes obtain an
independent assessment. Save each correction as a new numbered review
directory with its rationale and links to the replay evidence. Never replace
the original judgment or mix a corrected package build into the frozen run.

Run the unit and offline integration checks with
`FIELD_FREEZE="$freeze" python3 -B -m unittest discover -s tests`.
