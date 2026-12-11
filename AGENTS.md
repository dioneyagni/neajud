# Neajud — AGENTS.md

Rules that hold for every change. Details live in the docs below: **read only
what the task needs.**

| Working on… | Read |
|---|---|
| E2E specs, commands, logs, dev/E2E servers, dev backups, PR workflow | `docs/codigo/testes.md` |
| forms, dialogs, Turbo Streams, Stimulus | `docs/codigo/frontend.md` |
| a new route, query, model or controller action: access, uuids, deletion | `docs/codigo/dados-e-acesso.md` |
| jobs, upload processing, live updates (Action Cable) | `docs/codigo/jobs.md` |
| a calçado pedido: artes in it, grade by number, parts, pendências, price/cost per pair | `docs/dominio/pedido-calcado.md` |
| production stages, baixas, delivery, reposição | `docs/dominio/producao.md` |
| stock and materials | `docs/dominio/estoque.md` |
| previews, ImageMagick, UTIF, spot detection | `docs/dominio/previews.md` |
| users, the cliente final's access | `docs/dominio/acesso.md` |
| artes: the envelope, kinds and numbers, cor lisa, approval, referência/nome | `docs/dominio/artes.md` |
| DTF: etiqueta, pedido, prices, production | `docs/dominio/dtf.md` |
| tecido (corrida, cor lisa): pedido, prices, production | `docs/dominio/tecido.md` |
| catalog, moldes, cortes and their sizes | `docs/dominio/catalogo.md` |
| the map of the system (`config/mapa.yml`), empty screens, the wizard, the example and the tours | `docs/dominio/primeiros-passos.md` |
| an audit of the code: models, routes, deletes, where processing runs | `docs/current-state.md` |

**Where the product is going:** `docs/plano.md` (phases, domain, decisions) and
`docs/contexto-claude-code.md` (launch order, session decisions). Before
proposing new work, **don't read `plano.md` whole** (~150 thousand
characters): read its "Regras para o agente" once, find the stage with
`grep -n "Etapa 2.12" docs/plano.md` (or the `## ` headings) and read only
that part; search `contexto-claude-code.md` the same way. When this file and
the plan disagree, the plan wins for **new** work. The domain docs and the plan
are in Portuguese.

`README.md` is the quick start. A new stage documents itself in its area's file
(or a new one listed here), not in this file.

## Code style

- Functions: 4-20 lines. Files: under 500 lines. Split by responsibility.
- One responsibility per function and module (SRP). No duplication.
- Names specific and unique (<5 grep hits); avoid `data`, `handler`, `Manager`.
- Early returns over nested ifs. Max 2 levels of indentation.
- Exception messages include the offending value and expected shape.
- Rails conventions. Ruby: `bin/rubocop` (`-A` fixes). JS, ERB and CSS have no
  formatter: match the surrounding code.

## Comments

- Keep your own comments on refactor — they carry intent and provenance.
- Write WHY, not WHAT. Public functions: intent + one usage example.
- Reference issue numbers / commit SHAs when a line exists because of a bug.

## Tests

- Full suite: `bin/rspec && bash bin/e2e` (100% before merge; CI runs it on
  every PR). Locally run the E2E **once**: `bash bin/e2e --alterados`.
- Every public method gets an RSpec test; every user-visible flow an E2E test;
  every bug fix a regression test that fails without the fix. A modal: open,
  fill, submit, Cancel, centered. A JSON endpoint: `fetch` in E2E.
- External I/O is faked with named fake classes. Tests are F.I.R.S.T.
- E2E: uploads via `uploadFileAndWait` / `submitUploadAndWait`; wait for proof,
  never for time; a test asserting absence says why.
- A new spec goes into `E2E_SPECS` (`bin/e2e`) **and** `e2e/areas.yml`.
- An intermittent failure is never "noise": find the root cause or report it.
- Never run `bin/rspec` while `bin/e2e` runs (same test database), and never
  `bin/e2e` with `RAILS_ENV=development` (`unset RAILS_ENV`).

## Dependencies

- Inject dependencies through constructor/parameter.
- Wrap third-party libs behind a thin interface owned by this project.

## Logging

- A failure log in a job or service says what failed, which record (uuid) and
  the error, on one line.

## Commands

```bash
bin/rspec                     # unit + request tests
bin/rubocop                   # lint
bin/brakeman --no-pager       # security scan (stays at 0 warnings)
bin/check-residues            # debug statements and test leftovers
bash bin/e2e --alterados      # E2E the branch needs (--area <name>, --headed)
bin/dev-backup [label]        # snapshot dev data before anything risky
```

**Pre-commit** (before every push): `bin/pre-commit` (rspec, rubocop, brakeman,
check-residues). Prefer `bin/testar` to `bin/rspec`, `bin/ci-status <pr>` to
reading CI logs, and `bin/merge-pr <pr…>` only after the human says "merge".

## Workflow

1. Branch from an updated `main` (`fix/…`, `add/…`, `docs/…`).
2. Change; check the pages on the dev server (:3000) and its log and console.
3. RSpec, then E2E, then the dev server again; Pre-commit.
4. Conventional Commits (WHAT + WHY), push, open the PR. Change a PR body with
   `gh api -X PATCH repos/dioneyagni/neajud/pulls/<n> -F body=@file`
   (`gh pr edit` fails silently here).

- An agent may branch, commit, push and open or update PRs. **Merging is always
  done by a human**; never force-push `main` or delete branches you didn't
  create. There is no branch protection: never merge with red CI.
- One stage per PR (big features: 1/N, 2/N). At the end of each: changed files,
  what changed, tests run, problems found; wait for validation.
- The development database and `storage/stamps/` hold **real data: read only**
  without the human's agreement. A migration that transforms data runs on a
  copy (`bin/dev-backup`) with its rollback tested.
- Restart the dev server after changing the schema, `config/` or the Gemfile.
- **End of each round** (done, tests green, PR open) **and after the human merges**
  (`git checkout main && git pull`, delete nothing): run `bin/subir-servidores`.
  It restarts :3000 (dev, data kept) and rebuilds :3002 (empty database, the
  `../neajud-demo` worktree) on the current branch, for the human to test by hand.
  Details: `docs/codigo/testes.md`.
- Never `pkill -f`/`pgrep -f` here: select processes by port.

### Don'ts

- No rewrite and no frontend swap (React, Vue…).
- No `default_scope`; no physical deletion (only to anonymize personal data).
- No PSD, TIFF, AI, EPS or PDF processing inside the web request.
- No dependency without justification in the PR.
- No abstraction before a second real use (wrapping a library is not one).

### Checklist: new controller action

1. Add it to the `before_action`'s `only:` list.
2. Declare its permission (`exige…`) and a row in
   `spec/requests/permissoes_spec.rb`; query through `visiveis`.
3. `bin/rails routes`; E2E that opens the page and performs the action.

## Architecture

Monolithic Rails 8.1, SQLite3, Hotwire, SolidQueue/SolidCable, ImageMagick.
Files in `storage/stamps/<uuid>/v<N>/{original,preview}/`
(`storage/test_stamps/` in tests, disposable). System packages: `imagemagick`,
`exiftool`, `libtiff-tools`, `python3-pil`, `python3-numpy`, `python3-zstandard` (the montagem extraction, 2.14), `python3-cairosvg`, `ghostscript`, `librevenge` and the project's patched libcdr, built by `bin/instalar-libcdr` (its PDF, 2.14; issue #261); Node `utif` + `pngjs`; ICC profiles in `config/icc/`.

## Security

- Upload limit 1GB on the real file size; type identified by content.
- Files on disk are named by generated ids, never by user-typed text.
- Brakeman stays at 0; a `config/brakeman.ignore` entry needs a note.

## Access, ids and deletion (details: `docs/codigo/dados-e-acesso.md`)

- **Sign-in:** every page requires it. Controllers pass `**autoria` to logs and
  `excluir!`/`restaurar!`.
- **Permissions:** every action declares `exige :area, :nivel` / `exige_acao` /
  `exige_dono`; views hide with `pode?` / `pode_acao?` / `dono?` — never inside
  a partial rendered by broadcast (it has no user).
- **Visibility:** every query goes through `visiveis(Model)`, including `.or`
  branches and associations; a model without a rule raises; an action reading
  no client records declares `nao_le_registros`.
- **Public identifiers are uuids:** URLs, JSON (`id`, `<assoc>_uuid`), forms
  and params; never `<assoc>_id` with a uuid inside (Rails casts it to a wrong
  integer). `por_uuid!`, `atribui_por_uuid`.
- **Logical deletion:** `excluir!`/`restaurar!` (`Excluivel`), no cascade. Every
  listing, picker, search and JSON endpoint says `.ativos`; counts use
  `contagem_ativos`; new references to trashed records are refused
  (`recusa_excluido`); names stay unique across the trash.

## Gotchas (details: `docs/codigo/frontend.md`, `docs/codigo/jobs.md`)

- **Nested forms gotcha:** no `<form>` inside another, even inside a `<dialog>`;
  only a real click in E2E catches it.
- **Turbo Stream:** targets must always be in the DOM (hide, don't `if`).
- **Stimulus:** `event.target` is the clicked element, not the controller's.
- **Jobs** broadcast synchronously (never `*_later`), after `reload`, through
  `CanaisAoVivo` / `AoVivoChannel` — never `turbo_stream_from` /
  `broadcast_refresh`.
- `db/seeds.rb` is almost empty on purpose.

## Code names vs docs/plano.md names

| docs/plano.md | Code |
|---|---|
| Modelo (official category, e.g. Jogging [JGG]) | `Modelo` |
| Molde (the client's form) | `Molde` — swapped in migration `TrocaMoldeModelo` |
| Parte | `Peca` |
| Corte | `Arquivo` `category: "corte"` (DXF) + its `Tamanho` records |
| Arte | `Arte` (envelope) + its `Arquivo`s `category: "artes"` |
| Pessoa | `User` |
