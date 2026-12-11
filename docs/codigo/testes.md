# Tests, commands, workflow and system

The full detail behind `AGENTS.md`'s Tests, Commands and Workflow rules: read it when writing or debugging E2E specs, running the servers or opening a PR. Moved out of `AGENTS.md` on 01/12/2026.

## Tests

- Full suite: `bin/rspec && bash bin/e2e` (must pass 100% before merge).
- Every public method gets an RSpec test; every user-visible flow gets an E2E
  test. Private helpers are covered through the public method that uses them.
  Bug fixes get a regression test that fails without the fix.
- Mock external I/O (API, DB, filesystem) with named fake classes,
  not inline stubs.
- Tests must be F.I.R.S.T: fast, independent, repeatable,
  self-validating, timely.
- Check the feature on the dev server (:3000) — see Workflow step 2 — then
  run the E2E **once**, only what the change needs: `bash bin/e2e --alterados`
  (or `--area <name>`; `--headed` to watch a flow while debugging). Three runs in a row were the rule while dev and test
  shared a port and processing waited on fixed delays (Sep 2026); both are
  gone, and CI runs the whole suite on every PR.
- An intermittent failure is never "noise". Before calling it unrelated to
  your change: run the suite N times on your branch and N times on `main`,
  compare failure rates, and check request ordering in the failing run's
  `log/e2e/<run>/requests.log` (e.g. a `Started GET` arriving before the
  previous POST's `Completed`).
  Fix the root cause or report it; don't retry until green.

### E2E tests

- **Uploads**: always use `uploadFileAndWait(page, pathOrPaths)` or
  `submitUploadAndWait(page, n)` from `e2e/support/upload.js`. They wait for
  `upload_controller.js` to report `Upload complete (N ok, 0 failed)`, then
  for **the files that upload created** (`POST /arquivos` answers
  `{ uuid, arte_uuid }`, kept in the form's `data-upload-enviados`), polling
  `processamento.json` until final — so a spec may assume a processed file.
  Waiting for a card by file name was satisfied by an older namesake (CI
  05/10/2026).
- **Wait for proof, not time**: never `waitForTimeout` after an action, and
  never `waitForSelector` on something that already existed before the action
  (e.g. `.stamp-card` from the pre-upload gallery). Wait for a signal the
  action produces: a status text, `page.waitForResponse`, a count that grew.
  This is what made "DXF Mold Organization" flaky (fixed in #76).
- **Running one spec by hand** (`node e2e/<name>.spec.js` against
  `bin/rails s -e test -p 3001 -P tmp/pids/e2e-server.pid`, see "Dev server
  and E2E server run side by side"): the test server does **not** reload edited JS/CSS
  (Propshaft caches assets outside development). Restart it after changing
  `app/javascript` or stylesheets — otherwise you are testing the old code
  (a mutation check "passed" this way). `bin/e2e` restarts it on every run.
- **Asserting absence**: a test that checks something is *not* shown must say
  why in a comment (the business rule). Otherwise it can lock in a regression
  as expected behavior — "Size Selection: hidden by default…" did exactly
  that until #75.

## Commands

```bash
bin/rspec                     # unit + request tests (RSpec)
bin/testar [files]            # the same, printing only totals and failures
bin/pre-commit                # the four Pre-commit checks, one line each
bin/ci-status <pr>            # a PR's checks and why each failed one failed (--esperar waits)
bin/merge-pr <pr…>            # only after the human's "merge": green PRs in order, main synced, branches deleted
bin/rubocop                   # lint (rubocop-rails-omakase)
bin/brakeman --no-pager       # security scan (must stay at 0 warnings)
bin/check-residues            # guard: debug statements, tmp/debug_*, Debug* records, orphan stamps, e2e/ leftovers
bash bin/e2e                  # Playwright E2E (headless) on its own port :3001 — the dev server on :3000 keeps running
bash bin/e2e --headed         # Playwright E2E (visible browser)
bash bin/e2e --alterados      # only the specs the branch's changes need (e2e/areas.yml)
bash bin/e2e --area tecido    # one area's specs
```

`--alterados` reads the files changed since the branch left `main` (committed,
uncommitted and new) and matches them against `e2e/areas.yml`
(`bin/e2e-selecao`, `lib/selecao_do_e2e.rb`): docs and RSpec need no E2E; a
global file (schema, routes, layout, the central models, `e2e/support/`) or a
file in no area runs the whole suite; `autenticacao` always runs first, and
any spec of the `arquivos-*`/`pages-*` block runs the whole block (they reuse
each other's data). It prints why each area was chosen. **CI always runs the
whole suite.** A new spec goes into `E2E_SPECS` **and** an area of
`e2e/areas.yml` (both are checked); a new file that belongs to an area goes
into its patterns — otherwise it just runs everything.

**Pre-commit** (the one command to run before every push; CI runs the same checks):
`bin/rspec && bin/rubocop && bin/brakeman --no-pager && bin/check-residues`
— or `bin/pre-commit`, which runs the four (all of them, even after a failure)
and shows output only for what failed.

`bin/ci-status` marks a network failure (such as `apt-get` unable to fetch)
with the `gh run rerun` that retries it. `bin/merge-pr` refuses a PR that is
not open, is a draft, doesn't target `main`, conflicts, or lacks a green run of
any job in `.github/workflows/ci.yml`; it stops at the first refusal, keeps a
branch another open PR is based on and deletes local ones only with `git branch
-d`.

Locally the E2E prints only failures and each spec's `Results:` line;
`E2E_VERBOSE=1` (or `--headed`, or CI) shows the `PASS` lines too.

`bin/check-residues` exits 1 when any of these leaked into the repo:

1. Debug statements in `app/`/`lib/` (`binding.pry`, `byebug`, `debugger`, `console.log`/`console.debug`)
2. Orphan debug scripts under `tmp/` (`tmp/debug_*`, `tmp/*debug*/`)
3. Records named `Debug*` in the test + development databases
4. Orphan upload folders in `storage/stamps/` with no matching `Arquivo.uuid` in the development DB (`storage/test_stamps/` is RSpec/E2E-only and always disposable — not checked)
5. Untracked files in `e2e/` (temp DXF/TIF that a failed or aborted spec did not delete)

`bin/check-residues --list` prints findings and exits 0 (for local inspection).
The DB checks are skipped gracefully when a database is not prepared (CI).

`bin/e2e` wipes `storage/test_stamps/*` on every run so E2E uploads never accumulate. It also
removes untracked spec-generated files in `e2e/` (prefixes `e2e-`, `auto-detect-`, `UniqCorte`)
before and after the run; tracked fixtures are never touched.

Each `bin/e2e` run keeps its logs in `log/e2e/<YYYYmmdd-HHMMSS>-<pid>/`
(`log/e2e/latest` → newest; the last 10 runs are kept):

- `requests.log` — this run's slice of `log/test.log`, i.e. the Rails request
  log (`Started …` / `Completed …`). This is the one to read: in the test env
  requests are **not** written to the server's stdout.
- `server.log` — the server process's stdout/stderr (boot, Puma, crashes).

Each run starts on a fresh `log/test.log` (the old one moved to
`test.log.0`, `bin/e2e-logs.sh`): Rails rotates it at 100 MB, and a slice cut
at a byte offset of the old file came out empty for days (fixed 19/10/2026);
a rotation during the run is read across both files.

Before each spec the script appends a `=== [HH:MM:SS] spec: <name> ===` marker
to both, so a request can be traced to the spec that made it. The folder is
printed at the end of the run and next to the failed-spec list. In CI it is
uploaded as the `server-log` artifact on failure.

### storage/stamps vs storage/test_stamps

`storage/stamps/` holds real development/production uploads.
`storage/test_stamps/` holds only RSpec/E2E throwaway uploads — `bin/e2e` and
`spec/rails_helper.rb`'s `after(:suite)` both wipe it unconditionally, and it's
always safe to lose. `ArquivoVersion::STORAGE_BASE` picks the directory via
`Rails.env.test?`.

(They were one directory until Sep 2026: `bin/e2e`'s wipe silently deleted
real development uploads while their rows still said `processed`.)

### Development backups

`storage/development.sqlite3` and `storage/stamps/` are real, unversioned data
(`.gitignore`'d — no other backup exists). Snapshot before anything risky: a
new destructive script, a bulk delete you're not sure about, testing a
migration by hand.

```bash
bin/dev-backup              # snapshot now (storage/backups/<timestamp>/)
bin/dev-backup my-label     # snapshot tagged "<timestamp>-my-label"
bin/dev-restore --list      # see available snapshots
bin/dev-restore --latest    # restore the most recent one (asks to confirm)
bin/dev-restore <name>      # restore a specific one
```

`bin/dev-restore` refuses to run while `bin/rails server` is listening on
:3000 (stop it first) and asks for confirmation before overwriting. Keeps
the last 10 snapshots; older ones are pruned automatically on each
`bin/dev-backup`.

## Workflow: feature branches + CI guard

```bash
git checkout main
git pull
git checkout -b fix/what-was-done   # e.g. fix/per-color-measurements, add/png-export
```

1. **Changes** — make the code changes.
2. **Server check** — on the dev server (:3000; restart it after schema,
   `config/`, initializer or Gemfile changes), open the new pages with
   Playwright and watch `log/development.log` and the browser console. The
   development database and `storage/stamps/` hold real data: **read only** —
   never create, change or delete records there without the human's
   agreement (exercise writes in the E2E suite instead).
3. **Unit tests** — write tests for new public methods, add regression tests for fixed bugs. Run `bin/rspec` and fix the code until it passes.
4. **E2E tests** — write Playwright tests covering every new use case and UI interaction (buttons, fields, drag-and-drop, etc.). Don't break existing tests.
5. **Final check** — back on the dev server: the pages again, the log and the console.
6. **Commit** — Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`; release notes are generated from them — `docs/plano.md`), subject + body with WHAT + WHY
7. **Push** — `git push -u origin fix/what-was-done`
8. **GitHub PR** — open a Pull Request. To change its body later use
   `gh api -X PATCH repos/dioneyagni/neajud/pulls/<n> -F body=@file` (`gh pr edit` fails silently here).
9. **CI** — runs automatically (RSpec + RuboCop + Brakeman + residue check + full E2E via `bin/e2e`).
10. **Merge** — through the GitHub UI, only if CI is green.
11. **Cleanup** — delete the remote branch.

**What an agent may do on its own:** create branches, commit, push, and open
or update PRs (steps 1–8). **Merging (step 10) is always done by a human.**
Never merge, force-push to `main`, or delete branches you didn't create.

⚠️ **Branch protection is not enabled**: the repo is private (since 26/09/2026) and
GitHub Free doesn't offer branch protection for private repos (needs GitHub Team —
see Etapa 3.5 in `docs/plano.md`). The discipline is manual: never merge with red CI.

Before every push, run the **Pre-commit** command from the Commands section.

### Rules from docs/plano.md

- One stage per PR; big features become chained series (1/N, 2/N).
- At the end of each stage: list changed files, explain what changed, report tests run
  and problems found, then wait for human validation. Merge is always human.
- Every migration that transforms data runs on a copy first (`bin/dev-backup`) and has
  its rollback tested.
- Don'ts:
  - Don't rewrite the app or swap the frontend (no React, Vue or similar).
  - Don't use `default_scope` to hide deleted records.
  - Don't delete records physically (only when anonymizing personal data).
  - Don't process PSD, TIFF, AI, EPS or PDF inside the web request.
  - Don't add dependencies without justifying them in the PR.
  - Don't create abstractions before a second real use exists. This does not contradict
    "wrap third-party libs behind a thin interface" (Dependencies): wrap a library where
    the app calls it, don't build generic layers for our own code "just in case".

### Checklist: new controller action

When adding a new action to `ArquivosController` (or any controller with a `before_action`):

1. **Add the action to the `before_action`'s `only:` list** (forgetting it = `NoMethodError` on `nil`)
2. **Write an E2E test** that navigates to the page and performs the action (not just one that checks the route responds)
3. **Run `bin/rails routes`** to confirm the route exists before testing
4. **Run the pre-commit checks** before pushing

### Every new feature needs tests

- **E2E test** for every user flow (open page, interact, see result)
- **RSpec test** for business logic, services, models
- **Regression**: every bug fix comes with a test that reproduces the bug
- **JSON endpoint**: test with `page.evaluate(fetch(...))` in E2E
- **Stimulus controller**: test real interaction (click, input, submit) in E2E
- **Controller action**: test that it responds and persists the expected state
- **Modal/dialog**: test open, fill, submit, **close (Cancel)**, and check the post-redirect result. Also check positioning (centered in the viewport) via `getBoundingClientRect()`
- **Minimum coverage**: before merge, `bin/rspec && bash bin/e2e` must pass 100%

## Guard: never run bin/e2e with the wrong RAILS_ENV

`bin/e2e` truncates the database to guarantee a clean state. Run with
`RAILS_ENV=development`, it would destroy all development data. The script
has a guard clause at the top that aborts if `RAILS_ENV != "test"`.

An earlier `export RAILS_ENV=development` in the shell is what would do it:
`unset RAILS_ENV` before running it.

⚠️ Never run `bin/rspec` while `bin/e2e` is running: both use the **same test
database**, and each one's cleanup (RSpec transactions/truncation, `bin/e2e`'s
`db:test:prepare`) breaks the other — you get `StatementTimeout`s and records
vanishing mid-spec, not real failures. Run them one after the other.

## Servers for the human to test (end of each round)

After the PR is open, and again after the human merges (update the local
`main` first, delete no branch): `bin/subir-servidores`.

- **:3000** — the dev server on the real development database. Only restarted
  (its master, by `tmp/pids/server.pid`); no `db:reset`, no migration, nothing erased.
- **:3002** — the `../neajud-demo` worktree, checked out detached at the
  current commit, with its own **empty** database (`db:reset` on every run: `/`
  goes to `/configuracao`), pid in `tmp/pids/demo.pid`. It is how a new
  screen is tried from zero, with no real data around.
- Cookies of `localhost` are shared by every port: sign out of one to use the other.
- Never `pkill -f`: the script kills only the master it finds in the pid file
  and then checks the port is free.

## Dev server and E2E server run side by side

- **Development server: port 3000**, development database. Keep it running.
- **E2E test server: port 3001** (`E2E_PORT`, default 3001), test database,
  started and stopped by `bin/e2e`. Specs read the URL from `E2E_BASE_URL`
  (`e2e/support/runner.js`). It writes its PID to `tmp/pids/e2e-server.pid`,
  not the default `tmp/pids/server.pid` the dev server uses — sharing it made
  the second server refuse to boot.
- `bin/e2e` only ever stops a **leftover test server** on the E2E port
  (checked via `RAILS_ENV=test` in `/proc/<pid>/environ`). Anything else on
  that port — a dev server, another app — is refused with a message, never
  killed; pick another port with `E2E_PORT=3002 bash bin/e2e`.
- Running one spec by hand:
  `bin/rails s -e test -p 3001 -P tmp/pids/e2e-server.pid`, then
  `node e2e/<name>.spec.js` (restart that server after editing JS/CSS).
- **Restart the dev server after changing `config/initializers/`, the
  Gemfile or `config/*.yml`** — code reloading doesn't cover them. Example
  (Sep 2026): `inflect.irregular "funcao", "funcoes"` was added while the dev
  server ran; it kept looking for a table `funcaos` and every page returned
  500 until restarted (RSpec and E2E boot fresh, so they didn't catch it).
  Same after **testing a migration's rollback** (`db:rollback` + `db:migrate`)
  with the server up: it can cache the table's columns mid-cycle — creating
  a user failed with "unknown attribute 'trocar_senha'" although the column
  existed.
- Before trusting what `localhost:<port>` shows, check which environment is
  behind it: `tr '\0' '\n' < /proc/$(lsof -t -iTCP:3000 -sTCP:LISTEN)/environ | grep RAILS_ENV`
  (empty = development).

Never put a `pkill -f`/`pgrep -f` pattern in the same command line: it matches
the shell running it (an old `bin/e2e` killed itself this way, exit 144).
Select processes by port (`lsof -t -iTCP:<port> -sTCP:LISTEN`) instead.

If a run is interrupted (killed shell, Ctrl-C), check for orphans before the
next run — a leftover `node e2e/*.spec.js` + Chromium keeps hitting the new
server, creating and deleting records mid-run and producing dozens of unrelated
failures: `ps -eo pid,args | grep -E "node e2e|chrom|puma" | grep -v grep`.

## Architecture

Monolithic Rails 8.1, SQLite3, Hotwire, SolidQueue, ImageMagick.

```
storage/stamps/:uuid/v<N>/original/   # test env: storage/test_stamps/…
storage/stamps/:uuid/v<N>/preview/
```

(`ArquivoVersion#storage_dir`; `Stamp` was renamed to `Arquivo` in `312d326`,
but the storage directory and the `.stamp-card` CSS class kept the old name.)

## System dependencies

- `imagemagick` — previews, measures, colors
- `exiftool` — spot channel detection (`sudo apt install exiftool` or `libimage-exiftool-perl`)
- `tiffcrop` (`libtiff-tools`) — turns a DTF TIFF 90° for the RIP keeping every channel (Etapa 2.6b2: ImageMagick 6 dropped a spot channel); `tiffcp` (same package) compacts a corrida's or cor lisa's TIFF (Etapa 2.7c)
- UTIF.js + pngjs — Node.js packages for TIFF→PNG with spot channel support
- ICC profiles in `config/icc/` — `USWebCoatedSWOP.icc`, `sRGB.icc` (+3 printer profiles + XCMYK 2017.icc unused by code)

## Key constraints

- Every route, JSON and form value uses the `uuid` — see "Public identifiers are uuids"
- Supported extensions in `FileValidator::EXTENSION_TO_FORMAT` and `Arquivo::SUPPORTED_EXTENSIONS` (= `FileCategory.extensions`)
- CI coverage (`.github/workflows/ci.yml`): parallel jobs for brakeman +
  bundler-audit, importmap audit, `bin/check-residues`, rubocop, rspec, and e2e.
  The e2e job runs `bash bin/e2e` — the same entry point as local runs.
- `bin/e2e`'s `E2E_SPECS` array is the single list of E2E specs (and its
  order). A new `e2e/*.spec.js` must be added there and to an area of
  `e2e/areas.yml`; the script aborts if any spec file is
  unlisted (a spec missing there ran nowhere until Sep 2026).
- The former `e2e/arquivos.spec.js` is split into `arquivos-*.spec.js` and
  `pages-*.spec.js` (contiguous chunks, original order). They share one test
  DB, truncated once per `bin/e2e` run, and some reuse earlier files' data —
  keep their order in `E2E_SPECS`. Shared harness: `e2e/support/runner.js`
  (`runSpec`), fixture paths: `e2e/support/fixtures.js`.

