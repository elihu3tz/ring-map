# Julia notebook runner

This is an independent mathematical demonstration adapted from the supplied
Atzmoni notebook: continuous gates, clock scaling, complex phasors, relative
address vectors and an HDF5 demo. It does not implement the existing Python
ASSERT 1–5 ledger, grant permissions, or replace the external request policy.
The original Python pipeline, register files, tests, and workflows are untouched.

## Run locally (Julia 1.12, Python 3.12)

From the repository root:

```sh
python -m pip install -r julia/requirements-runner.txt
julia --project=julia -e 'using Pkg; Pkg.instantiate(); import IJulia; IJulia.installkernel("Ring map Julia", "--project=$(abspath("julia"))")'
mkdir -p equivalence_output
set -o pipefail
julia --project=julia julia/test/runtests.jl 2>&1 | tee equivalence_output/julia-tests.log
python julia/run_notebook.py --output equivalence_output
cp julia/Manifest.toml equivalence_output/Manifest.toml
julia --project=julia julia/build_ipycnb.jl notebooks/atzmoni_equivalence_pipeline.ipynb equivalence_output
```

The code cell in the notebook is self-contained and synchronized with
`run_pipeline.jl` (the test checks its exact source). Notebook execution happens
through IJulia: Python only hosts the Jupyter client, never runs the Julia code.
Use a separate output directory for each run.

## GitHub Actions

The Julia Notebook Runner runs on GitHub-hosted Ubuntu, for changes on
`julia/runner-001`, relevant pull requests to main, or manual dispatch once
registered on the default branch. It uses a bare Git repository and extracts
only explicitly listed files from the triggering commit using Git plumbing.
No checkout, remote push, elevated token, repository secrets, or authorization
policy change. Existing workflows retain their own triggers and semantics.
The job stops at the first failed test or execution. Successful runs publish
the executed notebook, HDF5, test log, resolved Julia Manifest and IPYCNB receipt
as artifact `ring-map-julia` (14-day retention). Dependencies are bounded,
not locked until instantiated; the exact resolved manifest is available as
an artifact for review.

## IPYCNB v1 format

UTF-8 JSON data (not Julia bytecode, not a standard Jupyter file, not an
authorization credential). No embedded executable payload or reader that
executes data. The filename is `atzmoni_equivalence_pipeline.ipycnb`.

* `format`: `ring-map/ipycnb`; `version`: 1; `status`: `notebook_executed`.
* `source`: basename and SHA-256 of the original notebook bytes.
* `julia_version`, `kernel`, `kernel_language_info`: observed runtime metadata.
* `git_commit`, `github_run_id`, `github_run_attempt`: environment values, or
  null locally; not signed proof of identity or authorization.
* `cells`: one-based notebook cell index, execution count, output count.
  Actual output is in the executed IPYNB artifact.
* `artifacts`: basename, size in bytes, SHA-256 of each named output,
  including the test log and, when present, the resolved Julia manifest.

The writer verifies that source cells match, every code cell was executed
without error, and the expected HDF5 schema and demo role vector are present.
The CI test step must succeed before the writer runs. The receipt alone
does not prove that tests passed, nor that the mathematical model is
equivalent to the Python ledger; consult GitHub's job conclusion and the log.
Hashes detect byte changes compared to an independently trusted receipt,
not authenticity against an actor able to rewrite both files. Treat receipt
and notebook content as data when inspecting; never execute unfamiliar inputs.

To verify artifacts, compute their SHA-256 locally and compare with
`artifacts[*].sha256`. To open the run outputs, use the Actions run's
`ring-map-julia` artifact. The original notebook remains unexecuted in Git.
