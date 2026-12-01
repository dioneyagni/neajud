# Data and access

The reasons and details behind `AGENTS.md`'s rules on sign-in, permissions, visibility, uuids, deletion, security and seeds. Moved out of `AGENTS.md` on 01/12/2026.

## Security

What exists today (verified against the code, Sep 2026):

- Upload limit 1GB, checked on the **real file size on disk**, never `Content-Length`
  or browser metadata (`ArquivoUploadService`).
- File type identified by **content**, not extension or browser MIME (`FileValidator`,
  `ArquivoUploadService.erro_de_tipo`); DXF/DWG/CAD can't be verified this way.
- Abuse: oversize uploads enqueue `AbuseDetectionJob`, which bans the IP (`Ban`) after
  repeated attempts; `lib/ban_middleware.rb` blocks banned IPs; `Rack::Attack`
  (`config/initializers/rack_attack.rb`) rate-limits.
- Files on disk are named by generated ids/uuids, never by user-typed text (the tamanho
  DXF extract used `tamanho.nome` and allowed path traversal — fixed in #97).
- Brakeman must stay at 0 warnings; an entry in `config/brakeman.ignore` needs a note
  explaining why it is a false positive (#97 found one "false positive" that was real).

Not done yet (targets in `docs/plano.md` "Segurança de arquivos" and Etapa 8.4): running
Ghostscript-based previews (PDF/EPS/AI) isolated with `-dSAFER` and limits, a project
ImageMagick `policy.xml`, disk encryption. The old idea of SQLCipher was dropped in favor
of disk encryption.

## Authentication (Etapa 0.5)

Every page requires a signed-in user (Rails 8 authentication generator:
`Authentication` concern, `Session`, `Current.user`, `bcrypt`). Only
`SessionsController#new/create` and the first-access setup are public.

- **Who did it:** controllers pass `**autoria` (`{ changed_by: request.remote_ip,
  user: Current.user }`, `ApplicationController`) to every log and to
  `excluir!`/`restaurar!` (fills `deleted_by_id`/`restored_by_id`). Views show
  `autor_do_log(log)`: the user's name, else the IP of pre-0.5 rows.
- **Action Cable** rejects connections without a session cookie
  (`ApplicationCable::Connection`).
- Users, first access, provisional passwords and the Usuários page:
  `docs/dominio/acesso.md`.
- **Tests:** request specs sign in as a dono automatically
  (`spec/support/autenticacao.rb`, `@usuario_logado`); tag a group
  `sem_login: true` to test signed-out behavior. E2E specs start signed in
  (`e2e/support/sessao.js`, called by `runSpec`); `autenticacao.spec.js` runs
  **first** in `E2E_SPECS` because it needs the empty database to exercise the
  setup screen, and opts out with `runSpec(…, { entrar: false })`.

## Permissions (Etapa 0.5, 2/4)

Decided 27/09/2026: instead of the plan's fixed perfis, the **dono edits a
grid** (`/funcoes`) and creates funções — many workers share one função.

- **Grid:** `Funcao#niveis` = level per área (`Autorizacao::AREAS`: pedidos,
  clientes, artes, catalogo, estoque, lixeira), 0 nenhum · 1 ver · 2 editar
  (create/edit) · 3 excluir; each level includes the lower ones. Lixeira stops
  at 2 = restaurar (`Autorizacao::NIVEL_MAXIMO`). `Funcao#acoes` = special
  actions (`baixar_producao`, `gerenciar_usuarios`, `aprovar_arte`). `Vinculo#acessos_extras`
  (same shape) can only **raise** a user's levels (UI in 3/4).
- **Dono** is a system função (`Funcao.dono`): everything, not editable, never
  deleted. Editing funções is dono-only on purpose (it grants permissions).
- **One entry point:** `Autorizacao` (`user.autorizacao.pode?(:pedidos, :editar)`,
  `pode_acao?`, `dono?`). An unknown área/level/action **raises** — a typo
  must not silently deny or allow.
- **Server:** controllers declare requirements with `exige :area, :nivel, only:`,
  `exige_acao`, `exige_dono` (`ControleDeAcesso`); refused → 403 page "Sem
  permissão" (JSON: `{ ok: false, error: "No permission: needs …" }`). **Every
  new action needs one** — `spec/requests/permissoes_spec.rb` holds one row per
  requirement (403 below it, allowed at it); add yours.
- **Arquivos** belong to Artes, or to Catálogo when they are cortes
  (`Arquivo#area_de_acesso`); the gallery lists only visible categories
  (`Arquivo.categorias_visiveis`); batch delete skips what the user can't delete.
- **Views** hide what the user can't do with `pode?` / `pode_acao?` / `dono?`,
  `pode_editar_arquivo?(arquivo)` and `pedido_editavel?(pedido)`.
- ⚠️ **Partials rendered by broadcast** (`arquivos/_card`, via
  `broadcast_replace_to`) have **no user**: never call `pode?` in them. Their
  controls are hidden by CSS from `<body data-pode-…>` flags in the layout.
- Tests: `entrar_com_funcao(niveis: { "pedidos" => 1 }, acoes: [...])` signs
  in a request spec as a user of such a função.

## Visibility: who sees which records (Etapa 2.8)

Decided 10/10/2026: the same screens for everyone; `Visibilidade` is the
**single place** that says, per model, which rows a person sees — the team
everything, a cliente final (a `Vinculo` with `client_id`; `User#cliente`)
only its client's (`DO_CLIENTE` paths; `COMUNS` for everyone; `DA_EQUIPE`
none). A model without a rule raises. Between empresas nothing is filtered:
each empresa is its own instance.

- **Every query goes through it:** `visiveis(Pedido).ativos…`,
  `visiveis(Arquivo).por_uuid!(…)` (another client's uuid → 404), in
  controllers, views and helpers (`helper_method`). Services that query get
  the visible scope injected (`SaldosDeEstoque.call(visiveis(MovimentoEstoque))`,
  `AgrupamentoDoUpload.call(…, candidatas: visiveis(Arquivo))`). An `.or(…)`
  branch must be visible too (`x.or(visiveis(Arquivo).where(…))`), and an
  association from a visible record to many others (`peca.moldes`) is not
  filtered — intersect it with the visible ids.
- **The guard** (`ControleDeVisibilidade`): outside production an action
  that finished (2xx/3xx) without calling `visiveis` raises, naming itself.
  Actions that read no client records declare `nao_le_registros only: …`.
- **The sweep** (`spec/requests/visibilidade_vazamento_spec.rb`): two
  clients' data, the other's marked "VAZOU"; signed in as a cliente final with
  every level, every GET route — with the other's uuids in the path and the
  query — must never show the mark. New routes are swept automatically.
- What a cliente final may see and do (client access, kinds open/closed,
  live updates per client, answering, uploading, drafts):
  `docs/dominio/acesso.md`.

## Public identifiers are uuids (Etapa 1.1, 1/5)

The integer id is the internal key only; nothing that leaves the server
carries it (a guessable sequence would let the future cliente final reach
other clients' records). Every entity includes `GeraUuid` (pure join tables,
`sessions`, the 1:1 `arquivo_image_metadata` and `itens_pedido_grade` — rows
addressed by tamanho name inside their item — don't need one).

- **URLs:** `GeraUuid#to_param` is the uuid, so path helpers build
  `/clients/<uuid>`; controllers look up with `Model.por_uuid!(params[:id])`
  (also on a relation: `@arquivo.arquivo_versions.por_uuid!(…)`). An integer
  id answers 404.
- **JSON:** `id` is the record's uuid (`{ id: c.uuid, name: … }`); a reference
  to another record is `<assoc>_uuid` (`modelo_uuid`).
- **Forms and fetch params:** name them `<assoc>_uuid` (`client_uuid`,
  `molde[modelo_uuid]`, `modelo[peca_uuids][]`), never `<assoc>_id` with a uuid
  inside: Rails casts `"8f3a…"` to the integer 8 and links the wrong record
  silently. Models declare `atribui_por_uuid :client, :modelo`
  (`AtribuiPorUuid`) so `Molde.new(client_uuid: …)` works; blank unlinks, an
  unknown uuid raises `RecordNotFound`. Filters use a subquery:
  `where(modelo: Modelo.where(uuid: params[:modelo_uuid]))`.
- Tests: `spec/requests/uuid_publico_spec.rb` checks pages, JSON endpoints and
  forms; add a row when you add an endpoint.

## Logical deletion (Etapa 0.4)

Nothing a user deletes is physically destroyed. `Arquivo`, `Client`, `Molde`,
`Modelo`, `Peca` and `Pedido` include `Excluivel` (`app/models/concerns/excluivel.rb`):
`excluir!(changed_by:)` / `restaurar!(changed_by:)` set `deleted_at` / `restored_at`
and write an `ExclusaoLog`; `/lixeira` lists them with Restore.

- **No `default_scope`.** A trashed record must keep showing where it is already
  used (a pedido's arte, a molde's client), with `selo_excluido(record)` (the
  "excluído em" badge). So every **listing, picker, search and JSON endpoint**
  must say `.ativos` explicitly — `Client.ativos.order(:name)`,
  `@modelo.pecas.ativos`, `Arquivo.ativos.where(...)`. Lookups by id/uuid for a
  show page stay unscoped. When you add a query that feeds a list or a
  `<select>`, add `.ativos`.
- **Counts on index pages** use `Model.contagem_ativos(as: "x_count")` (Arel),
  not `COUNT(DISTINCT table.id)`, so trashed children aren't counted.
- **New references to trashed records are refused** by `ReferenciaAtiva`
  (`recusa_excluido :client, :molde` on the referencing model). Rows that
  already pointed at the record stay valid. A controller that assigns a
  reference must report the validation error, not raise.
- **No cascade.** Trashing a client leaves its moldes, stock and arquivos as
  they are. `dependent:` options on these models only matter for internal hard
  deletes (tests, future "empty trash").
- **Files stay** in `storage/stamps/<uuid>` for trashed arquivos.
- **Names stay unique across the trash.** `create` actions check the name
  first and answer with `record.aviso_na_lixeira` (restore instead of a duplicate).
- **Trashed pedidos are frozen** (`PedidosController#recusar_pedido_excluido`,
  `Pedido#editavel?`); a draft that uses a trashed arte or corte can't be
  confirmed (`PedidoBloqueiosService` `:arquivo_excluido`).
- Still physical on purpose: removing an item / zeroing a size of a **draft**
  pedido, unlinking a corte from a molde, removing a part from a molde
  (`remover_parte`), a trabalho unchecked on a machine (its histórico keeps
  it, Máquinas 1/5), removing a calendar exception (a setting about the
  future, Painel 2/4a — since Máquinas 3/5a only before it ends: a stop
  that happened stays, with "voltou a funcionar"), derived data rebuilt by reprocessing (tamanhos, cut
  layers), and the queue's photos past 7 days (`FotoDaFila`, Painel 3/4b —
  the virada's record, `ViradaDoPedido`, stays) and each stage's first
  plan 7 days after the delivery (`PlanoDaEtapa`, Painel 3/4b2).

## db/seeds.rb is (almost) empty on purpose

No seed data: materials and clients are created through the app, and each E2E
spec provisions what it needs through the app's own endpoints
(`ensureGrupo`/`ensureCor`/`ensureClient`). `CorMaterial` names are capped to
`CorMaterial::COLOR_HEX` so every color has a real swatch.

The development database has its own starting groups and materials
(decided 28/10/2026): `bin/rails dev:semear` takes a `bin/dev-backup`, then
**only adds** what is missing from `db/seeds/desenvolvimento.rb`
(`SemeadorDeDesenvolvimento`) — an existing group, color or material is never
changed. It refuses any other environment, and `db:seed` never runs it.

One exception (rede editável 1/2, 09/11/2026): `db/seeds.rb` imports the
initial dublagem network (`db/seeds/rede_de_dublagens.yml`, `bin/rails
rede:importar`, only adds) so a new instance starts with it — except in the
test environment, where `bin/e2e` imports it itself and RSpec specs that dub
import it per example (`spec/support/construcoes.rb`); see
`docs/dominio/estoque.md`.
