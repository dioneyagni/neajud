# Background processing

Read it when touching jobs, uploads' processing or live updates. Moved out of `AGENTS.md` on 01/12/2026.

## Background processing (Solid Queue + Solid Cable)

Since Etapa 0.3, `ArquivoProcessingJob` is enqueued (`perform_later`) by
`ArquivoUploadService` and `upload_version`; the request only stores the file
and the version starts `pending` → `processing` → `processed`/`failed`.

| Where | Jobs | Cable (live updates) |
|---|---|---|
| Production | Solid Queue inside Puma (`SOLID_QUEUE_IN_PUMA`) | Solid Cable |
| Development | Solid Queue inside Puma (`config/puma.rb` enables it in development) — `bin/rails server` alone processes uploads | Solid Cable |
| E2E server (`bin/e2e`) | Solid Queue inside Puma (`E2E_SOLID_QUEUE=1`) | Solid Cable (`CABLE_ADAPTER=solid_cable`) |
| RSpec | inline (specs assert on the processed result) | test adapter |

Development and test have their own `*_queue.sqlite3` and `*_cable.sqlite3`
(`config/database.yml`); `bin/e2e` recreates the test ones every run.

How the UI learns the result (`Arquivo#broadcast_status_change`, called when a
version's status changes):

- the gallery card is replaced on every change ("Na fila", "Processando");
  cards carry `data-status` and `data-filename`;
- the arquivo page and the pedidos using the arte morph-refresh **only when
  processing ends** — never mid-edit.
- Each goes only to who may see it, over `AoVivoChannel` (see `docs/dominio/acesso.md`,
  3b): subscribe with `canal_dos_cartoes` / `canal_do_registro`, refresh with
  `CanaisAoVivo.recarregar`, never `turbo_stream_from` / `broadcast_refresh`.

The automatic size search and preparing a corte's sizes run here too:
`docs/dominio/catalogo.md`.

Gotchas found while building it:

- The worker is a **separate process**: the in-process `async` cable adapter
  never reached the browser. Anything that broadcasts from a job needs Solid
  Cable (or another cross-process adapter).
- Broadcast **synchronously** from inside the job (`broadcast_replace_to`,
  `broadcast_refresh`), not `*_later`: queued broadcasts ran out of order and a
  late refresh reset an editor the user had just opened.
- **Reload** before broadcasting: the job's `arquivo` cached its
  `approved_version` as another object, so it still read "processing" and the
  final update never went out (regression spec in
  `spec/models/arquivo_broadcast_status_spec.rb`).
- A broadcast sent while the page is still (re)connecting to the cable is
  **lost** (seen after an upload reload, mostly in `--headed`). Safety net: while
  queued, the card, the arquivo banner and a pedido piece carry the
  `processamento` Stimulus controller, which polls `GET /arquivos/:uuid/processamento`
  every 2s until the state is final (card: swaps itself via turbo-stream; pages:
  reload). The E2E "Without the live connection…" blocks WebSocket to prove it.
