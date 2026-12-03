# Accumulation / REG / ASSERTS

Runnable experimental workspace based on the supplied conversation excerpt. The original is preserved verbatim in `source/accumulated-original.txt`. The 20–30 iteration observation and conditional 30-year estimate are recorded as hypotheses, not results. The geometry is illustrative only.

## Execution
CPython 3.12 and 3.13 via uv; PyYAML 6 is required. The supplied environment has both interpreters and PyYAML. On a fresh machine install the project requirements with uv sync; then use uv run (without --no-project) or make PyYAML available to the selected interpreter. No external input is executed. The code inspects only locally compiled marshal data.

```sh
./bin/input cache
PYTHON_VERSION=3.13 ./bin/input cache
./bin/input --repo runtime.git observe --owner user --state unknown --statement true
./bin/input --repo runtime.git assert 1 fixtures/first.yaml fixtures/first.yml
./bin/input --repo runtime.git assert 2 fixtures/real.yml
./bin/input --repo runtime.git assert 3 fixtures/third.yaml
./bin/input --repo runtime.git assert 4
./bin/input --repo runtime.git assert 5
./bin/output --repo runtime.git
./bin/diff runtime.git
```

The examples are synthetic, NOT evidence about the user, clinical subjects or an AI model. Use a new runtime repository for a new pipeline. Observations appended before ASSERT 1 are frozen for that pipeline; later observations remain visible in the observation history, not silently mixed in.

| Gate | Inputs | Operation |
|---|---|---|
| 1 | YAML + YML | Parse both. Match explicit, non-null claims on the remaining keys. |
| 2 | real YML | Read explicit claims for remaining keys only; single-source decision is recorded as such. |
| 3 | new YAML | Reuse exact YML bytes from gate 2. Replay previous results against fixed source, reopen conflicts, emit diff, verify partition. |
| 4 | stored remainders | Keep historical remainders, carry still-open keys into original output, which becomes next input. |
| 5 | gate 4 output | Check exact handoff; without new decision evidence, leave unresolved values open. Stop does not imply success. |

Evidence contract: YAML mapping `decisions: {inner_radius: 1}` is a provisional explicit-input rule added for this implementation, not a claim that the user's original decision rules have been finalized. Missing, null, invalid or unsupported inputs do not imply false. Arbitrary valid YAML is recorded but does not decide a key without that field. The last card remains reserved and never guessed. The parser is PyYAML SafeLoader with duplicate/non-string mapping keys rejected; it is not a universal validator of all YAML schemas.

Runtime Git is a separate bare repository; each accepted stage creates a snapshot with input bytes, SHA-256, results, timings, parent history, and a compare-and-swap ref update using Git plumbing (`hash-object`, `mktree`, `commit-tree`, `update-ref`). The observation branch is separate. Git history is not tamper-proof against an administrator who can rewrite refs. No remote is automatically pushed. CPython assertions are explicit checks even under optimization; actual bytecode is compiled per interpreter. The tables in reg.json are historical declarations, not verified claims about product behavior.

```sh
uv run --no-project --python 3.12 python -m unittest discover -s tests -v
uv run --no-project --python 3.13 python -m unittest discover -s tests -v
```

## Supplied source run (not synthetic)

The four added source files are preserved in `source/saved/`; their original byte hashes are recorded in `registers/saved-sources.json`. Replay the five gates with either interpreter against a fresh runtime ledger:

```sh
PYTHON_VERSION=3.12 ./bin/input --repo fresh-runtime.git supplied \
  'source/saved/code(1).yaml' 'source/saved/code(1).yml' \
  'source/saved/string(1) (1)(1).raw' 'source/saved/string(1)(2).raw'
```

The supplied YAML/YML filenames hold text, not valid YAML documents. They differ by seven bytes, and compare equal only under an explicit test of outer ASCII whitespace removal. Nothing was trimmed in the originals. No distinct third YAML was supplied. The `supplied` command records these limitations; it replays the available pair and does not misrepresent the replay as fresh evidence. ASSERT 1–3 therefore do not satisfy their source-validation requirements. ASSERT 4–5 confirm handoff integrity, not resolution of the 12 open remainders. Both RAW bitmaps and their unknown positions are retained; duplicate bytes do not establish independent evidence.

Observed output: `runs/supplied/summary.json`, `runs/supplied/yaml-yml.diff`, and the per-version JSON reports. The actual runtime history is available on `supplied/cpython-3.12` and `supplied/cpython-3.13` branches; these are ledger histories, not executable source branches.

The original C++ snippets were extracted into `cpp/ring.cpp`, with added compile-time assertions for all 22 IDs and their adjacent guard/supervisor roles. It is a topology check only, not an implementation of an unprovided permission or deficit-selection rule.

```sh
g++ -std=c++20 -Wall -Wextra -pedantic cpp/ring.cpp -o /tmp/ring-check
/tmp/ring-check
```

The Git bundle export is a cloneable Git repository, not a ZIP archive. No remote push has occurred.
