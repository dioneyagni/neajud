# Primeiros passos: o mapa, as telas vazias e o exemplo

Série decidida em 26/11/2026, depois da pesquisa de estados vazios (o
"Mapa do Neajud": Basecamp, o código aberto do Campfire e guias de design).
Objetivo: o sistema não começar vazio e ensinar o próximo passo.

| Etapa | O que entra |
|---|---|
| **1/6** | `config/mapa.yml` e as telas vazias (esta página) |
| **2/6a** | O assistente inicial: os passos, o que cada um grava, o aviso no Painel (abaixo) |
| **2/6b** | Esconder o que a fábrica não produz; "O que produzimos" em Parâmetros › Empresa (abaixo) |
| **3/6** | A marca de exemplo: `Visibilidade`, mostrar/ocultar por pessoa, banner, "Apagar o exemplo" |
| **4/6a** | O exemplo do DTF e o serviço `CriarExemplo` (abaixo) |
| **4/6b** | O exemplo do tecido (corrida e cor lisa) (abaixo) |
| **4/6c** | O exemplo do calçado (molde e corte de amostra) (abaixo) |
| **4/6d** | O exemplo da dublagem (abaixo) |
| **5/6a** | A tela de boas-vindas e os atalhos (abaixo) |
| **5/6b** | O passeio: balões sobre o exemplo (abaixo) |
| **6/6** | Os tours curtos por página na primeira visita, e o "?" para refazer (abaixo) |

Decisões (26/11/2026): Q1 dados de exemplo com exibir/ocultar; Q2a no mesmo
banco, cada registro marcado, ocultar pela `Visibilidade`, a fila real nunca
conta o exemplo; Q3a mostrar/ocultar por pessoa, "Apagar" só o dono, o
cliente final nunca vê o exemplo, com balões guiados; Q4a tour por página na
primeira visita; Q5a o exemplo segue os tipos marcados no assistente; Q6 uma
tela de boas-vindas com play, ou atalhos para quem não quiser; Q7a no play o
sistema digita e salva, a pessoa clica Próximo; Q8a `config/mapa.yml` é a
fonte única; Q9a ícones no estilo dos da Lixeira, na cor do bloco.

## O mapa (`config/mapa.yml`, 1/6)

Cada parte do sistema (29, em 7 blocos: Empresa e acesso, Catálogo, Artes,
Comercial, Materiais e estoque, Produção, Programação) diz:

- `bloco`, `pagina` (o nome da rota), `icone` (em `app/assets/images/icons/partes/`);
- `precisa` (o que precisa existir antes) e `alimenta` (para onde os dados vão);
- `preenche`: `vem` (já vem pronto), `assistente`, `pessoa` ou `sistema`;
- `vazio`: `titulo`, `texto`, `acao` (`link`, `post`, `dialogo` ou `ancora`,
  com a `permissao` — `"area:nivel"`, `"acao:<ação>"` ou `"dono"`), `falta`
  (as contagens do "o que vem antes") e `depois` (mostra para onde leva).

`MapaDoSistema` lê o arquivo uma vez (`LeitorDoMapa` valida): uma ligação para
uma parte que não existe, uma página ou ação sem rota, um tipo de ação
desconhecido ou uma contagem sem contador dá erro, com todos os problemas de
uma vez. As contagens (`MapaDoSistema::CONTADORES`) contam pelo `visiveis`
de quem olha; a dos ritmos só fica "ok" com todas as etapas.

## As telas vazias (1/6)

Canvas "Primeiros passos", pranchetas 1–6. A regra do Basecamp: um título
com "ainda", até três linhas, uma ação. `estado_vazio(:parte, tamanho:)`
(`EstadoVazioHelper`, `shared/_estado_vazio`) desenha:

- `:pagina` — a lista inteira vazia: ícone grande, botão principal;
- `:secao` — uma parte da página vazia: ícone ao lado, borda tracejada,
  botão secundário;
- `:linha` — numa tabela, quando o vazio é normal ("Nenhuma parada").

"O que vem antes" (`falta`): para a equipe, cada item com ✓ ou ○ e a
contagem ("3 cadastrados", "nenhuma ainda"), e o **primeiro que falta vira a
ação principal** (Pedidos sem arte → "Enviar arquivos", na galeria). O
cliente final não vê essa lista, nem o Painel vazio. A ação só aparece para
quem pode fazê-la.

O outro tipo de vazio, um filtro que não deixou nada, é só texto:
`estado_sem_resultado("Nenhum pedido com esse filtro", limpar: pedidos_path)`.

Páginas com tela vazia na 1/6: Clientes, Peças, Moldes, Artes (a galeria,
`#upload`), Pedidos, Materiais, Construções, Turnos, Máquinas, Paradas (a
linha) e o Painel (quando não há pedido nenhum). As outras partes já estão
no mapa para as etapas seguintes.

## O assistente inicial (2/6a)

Decidido em 20/11 (Q1a–Q7a) e desenhado em 26/11 (canvas "Primeiros passos",
pranchetas 7–13). Aparece logo depois do primeiro acesso (`ConfiguracaoController`
→ `/assistente`), só para o dono, com cabeçalho próprio (layout `assistente`).

- **Os passos são uma lista** (`PassosDoAssistente::TODOS`): quantos são não
  está fechado (26/11: "não sei quantos passos vão dar"). Acrescentar, tirar
  ou reordenar é uma linha ali, uma view `assistente/_passo_<chave>` e um
  método `aplicar_<chave>` em `AplicarPassoDoAssistente`; a barra e o
  "faltam N de M" acompanham. Hoje: o que produzem · quem trabalha ·
  horário · máquinas · materiais.
- **O conteúdo é `config/assistente.yml`** (`ConteudoDoAssistente`): os tipos
  (Calçado/Vestuário, DTF, Tecido em corrida, Tecido em cor lisa, Dublagem)
  com os trabalhos de máquina e os materiais típicos de cada um, a frase de
  cada função, os turnos propostos (Manhã 08–12, Tarde 13–18, seg–sex), os
  materiais e as regras dos grupos (as mesmas que a rede de dublagens e as
  sementes do dev usam).
- **Cada passo grava ao avançar** e só acrescenta: tipos e de quem é o
  tecido na empresa (`tipos_produzidos`, `tecido_de`); a função desmarcada
  vai para a Lixeira (com pessoas, continua e avisa); turnos novos (um nome
  que existe fica como está) e os feriados nacionais do ano; uma máquina por
  linha (`SalvarMaquina`); os materiais marcados com seus grupos
  (`CadastroDeMateriais`, compartilhado com `dev:semear`) e, se a empresa não
  tem, o papel padrão e o filme do DTF (grupo próprio, "Filme DTF"). Um
  material que um grupo já existente recusa fica de fora com aviso, sem
  travar o passo.
- **Abrir um passo não grava nada.** Onde parou (`assistente_passo`) muda ao
  avançar, em "Fazer depois" e no primeiro acesso. "Fazer depois" deixa
  tudo ligado e o Painel mostra ao dono "Termine o assistente · faltam N de
  M", com "Continuar de onde parei", até concluir (`assistente_concluido_em`).
- **Refazer** em Parâmetros › Empresa: o que já existe aparece como feito
  (turnos, máquinas, materiais) e só o que for marcado a mais entra.

## O que produzimos (2/6b)

Decidido em 20/11 (Q1a), desenhado no canvas "Primeiros passos", prancheta 12.
`OQueProduzimos` (`.atual`) lê `empresa.tipos_produzidos`; **sem resposta
(nil) vale tudo**, como antes do assistente. Cada tipo ligado/desligado em
Parâmetros › Empresa › "O que produzimos" (`TiposProduzidosController`, uma
chave por tipo que salva ao virar).

- **Some** o que é do tipo desligado: no menu, Modelos/Peças/Moldes (calçado)
  e Cores (cor lisa); em Materiais, Construções, Dublagens e a Rede (sem
  dublagem); "Pedidos de tecido" (sem corrida e cor lisa); o tipo de arte no
  upload, na galeria, na página da arte e na conferência; a busca do pedido
  (molde, DTF, tecido) e a Construção do item; o botão "Pedido" do cartão; o
  filtro de tipo do Painel; os Parâmetros do DTF, do tecido, da dublagem, o
  papel e o custo por par; os preços do cliente; as linhas de Ritmos e os
  trabalhos de Máquinas; o "molde" do "o que vem antes" dos Pedidos vazios.
  Ritmos escondidos também não são salvos (a linha não vem no formulário).
- **Nada é apagado**: o que já existe do tipo continua nas listas e nas
  páginas; um tipo que o registro já tem continua na lista dele (a arte
  mantém o seu tipo; a máquina, o seu trabalho). Ligar de novo traz tudo.
- **Recusa**: `Empresa` não deixa tirar um tipo com pedido aberto (não
  entregue; rascunho vazio não conta; dublagem: itens com construção e
  ordens geradas) — vale para os Parâmetros **e** para o assistente
  (`EmAbertoDoTipo.motivo`). A mensagem diz quais (#uuid) e manda entregar ou
  mandar para a Lixeira (não há "cancelar" ainda). Nem o último tipo sai.
- **Novo registro**: `Arte` e `ItemPedido` recusam um tipo desligado; o
  arquivo enviado sem tipo vira o primeiro produzido.

## A marca de exemplo (3/6)

Só o mecanismo: os dados de exemplo em si vêm na 4/6.

- **A marca:** coluna `exemplo` (boolean, padrão falso) em `clients`, `moldes`,
  `arquivos` e `pedidos`. Uma `Arte` não tem coluna: some quando um dos seus
  arquivos é exemplo; `ItemPedido` e `BaixaProducao` seguem o pedido.
- **Ocultar:** `users.mostra_exemplo` (padrão verdadeiro), por pessoa.
  `Visibilidade.new(cliente, mostra_exemplo:)` filtra as linhas marcadas em
  `escopo`; o cliente final nunca vê exemplo. Por isso toda leitura que passa
  por `visiveis` já obedece, e a fila real não conta o exemplo.
- **Aviso:** o banner do layout (`layouts/_banner_exemplo`) aparece para a
  equipe enquanto houver exemplo ativo: "Ocultar o exemplo" /
  "Mostrar o exemplo" (`PATCH /exemplo?mostrar=0|1`) e, só para o dono,
  "Apagar o exemplo" (`DELETE /exemplo`).
- **Apagar:** `ExemploDaEmpresa.apagar!` manda cada registro marcado para a
  Lixeira (exclusão lógica, sem cascata); dá para restaurar.
- **Limite conhecido:** as atualizações ao vivo (`CanaisAoVivo`) montam o
  escopo sem a preferência da pessoa; quem ocultou o exemplo pode ver uma
  linha de exemplo chegar ao vivo até recarregar.
- Migração `AdicionaMarcaDeExemplo` (backup `20261202-090155-antes-marca-exemplo`,
  rollback testado).

## O exemplo do DTF (4/6a)

Decidido em 02/12/2026: criado por botão, enxuto, uma imagem de amostra por
enquanto, e a 4/6 em três PRs por tipo.

- **Botão:** Parâmetros › Empresa › "Dados de exemplo" (`POST /exemplo`, só o
  dono) enfileira `CriarExemploJob`; os arquivos são processados no job, nunca
  na requisição. Enquanto houver exemplo ativo o botão some e o banner assume.
  O 5/6 (o play) chama o mesmo serviço.
- **`CriarExemplo`:** só cria se não houver exemplo ativo (`:ja_existe`). Faz o
  cliente ("Cliente de exemplo", com sufixo se o nome já existir na Lixeira) e,
  para cada tipo que a fábrica produz (`OQueProduzimos`), chama o construtor
  do tipo (`CONSTRUTORES`). Tipo sem construtor ainda é pulado.
- **`ExemploDtf`:** uma etiqueta em dois tamanhos (P 40 mm e M 60 mm, pelo
  upload e processamento reais) e quatro pedidos de rolo: rascunho,
  confirmado, em produção (baixa da Impressão) e entregue. Passa pelos
  serviços do app (`ConfirmarPedidoSemCorte`, extraído do controller,
  `RegistrarBaixaService`, `EntregarPedidoService`), então é tão válido quanto
  o feito por uma pessoa. O cliente ganha preço por metro/corte.
- **Imagens:** todo `.tif` em `config/exemplo/` (o formato que uma arte aceita);
  `AmostrasDoExemplo` reduz cada uma ao tamanho pedido a 300 dpi. Para ter
  mais variedade, é só soltar outros `.tif` lá.
- **Limite conhecido:** a página não atualiza sozinha ao fim do job; o banner
  aparece ao recarregar.

## O exemplo do tecido (4/6b)

Mesmo botão e mesmo `CriarExemplo`: o construtor `"tecido"` roda quando a
fábrica produz corrida ou cor lisa (`OQueProduzimos#tecido?`).

- **`ExemploTecido`:** cadastra o Oxford e o papel do assistente
  (`CadastroDeMateriais`, sem mexer no que já existe), uma corrida (12,5 m) e
  uma cor lisa (3 m) pelo upload e processamento reais, e quatro pedidos com as
  duas: rascunho, confirmado, em produção (baixa da Impressão) e entregue
  (baixa da Calandra). Sempre cria as duas obras, mesmo se só uma das duas
  estiver marcada.
- **Material:** o tecido é do cliente (`dono_tecido: "cliente"`, sem preço do
  tecido da empresa) e a entrada de 200 m de tecido e de papel vem com o
  exemplo, para nenhuma baixa esperar material. O cliente ganha o preço de
  impressão por metro.
- Confirma por `ConfirmarPedidoSemCorte` e confere `PedidoBloqueiosTecido` antes:
  se o exemplo não puder ser confirmado, o job falha dizendo o que falta.

## O exemplo do calçado (4/6c)

Decidido em 02/12/2026: a dublagem fica para a 4/6d (precisa da rede de
ligantes, das construções e do preço do dublado).

- **`ExemploCalcado`:** um molde ("Exemplo", oficial do primeiro modelo cuja
  grade tem 29 e 30, R$ 25 por par) com Lateral e Língua; um corte de cada
  parte, do DXF de `config/exemplo/` (subido, processado e organizado como a
  tela de organização faz: `TamanhoReplacementService`, `organized`, molde
  ligado, `PreparacaoTamanhosJob`); uma arte com um arquivo por parte
  (`config/exemplo/*.tif`) ligado ao tamanho 29-30 do corte; e quatro pedidos de
  10 pares do 30: rascunho, confirmado, em produção (Impressão) e entregue
  (Impressão, Corte, Estamparia e a Conferência contando tudo).
- **Material:** o Oxford do assistente (do cliente) e o papel, com 200 m de
  entrada cada, para nenhuma baixa esperar material.
- **`ConfirmarPedidoCalcado`:** extraído de `ConfirmacaoDoPedido` (o caso de um
  só cliente: preços por par, dono do tecido, status); a divisão por vários
  clientes continua no controller.
- Exige um modelo oficial com 29 e 30 na grade (`catalogo:sincronizar`); sem
  ele o job falha dizendo isso.

## O exemplo da dublagem (4/6d)

Fecha a 4/6: todo tipo do assistente tem seu construtor em `CriarExemplo`. As
partes comuns dos quatro (`ExemploDtf`, `ExemploTecido`, `ExemploCalcado`,
`ExemploDublagem`) ficam em `ConstrutorDeExemplo`: cadastrar os materiais do
assistente, dar entrada no estoque, subir e processar um arquivo, registrar a
baixa e o mínimo de metros do dono.

- **`ExemploDublagem`:** importa a rede de dublagens (só acrescenta), cadastra o
  Oxford, a Lona, o papel e um filme de 35 µm e monta a construção Oxford
  sobre Lona (R$ 46 por metro, dubla antes da estampa, marcada `exemplo`). Dá
  entrada nos componentes, gera e faz uma ordem de 50 m (o dublado entra no
  estoque) e cria uma corrida de 12,5 m com quatro pedidos estampados no
  dublado: rascunho, confirmado, em produção (Impressão) e entregue
  (Calandra). O dublado do estoque cobre os três confirmados.
- **Apagar e criar de novo:** o nome da construção continua único na Lixeira, então
  o exemplo seguinte restaura a construção do exemplo apagado em vez de criar
  outra. `construcoes.exemplo` é a marca (migração `AdicionaExemploAConstrucoes`,
  backup `20261203-082833-antes-exemplo-dublagem`, rollback testado).
- **Sem exemplo, sem cliente:** `CriarExemplo` devolve `:nada_a_criar` (e não cria o
  cliente) quando a fábrica não produz nenhum tipo.
- **Fora do exemplo:** a dublagem feita no pedido (depois da estampa, com cola)
  não tem exemplo; só a que passa pelo estoque.

## A tela de boas-vindas (5/6a)

Decidido em 03/12/2026: só a tela e os atalhos agora (o play com balões é o
5/6b), e a equipe também vê, uma vez.

- **Quem e quando:** `users.boas_vindas_pendente` (padrão falso: quem já existe
  não é "novo"). Liga em `ConfiguracaoInicialService` (o dono) e em
  `CadastroDeUsuarioService` (usuário novo da equipe; cliente final não). O
  dono cai nela ao **concluir o assistente**; os outros, no primeiro login
  (`pagina_inicial`). O dono com o assistente por terminar não é desviado.
- **Abrir marca como vista** (`GET /boas_vindas`): clicar num atalho não a
  traz de volta; a rota continua aberta para quem quiser rever. Só a equipe.
- **Atalhos:** `AtalhosDeBoasVindas::PARTES` (cliente, arte, pedido, painel),
  com ícone, nome e página do `config/mapa.yml`; o que a pessoa não pode fazer
  (a `permissao` da ação vazia do mapa) não aparece. O dono vê também "Criar o
  exemplo" (o mesmo `POST /exemplo`, que volta para a tela) enquanto não há
  exemplo.

## O passeio (5/6b)

Decidido em 03/12/2026: o play virou **passeio** — o sistema não digita em
formulários (frágil a cada mudança de campo); os balões levam por telas reais
sobre o exemplo que já existe, e a pessoa clica Próximo. Toda a equipe pode
fazer.

- **Começar:** "Fazer o passeio" na boas-vindas (`POST /passeio`): liga
  `mostra_exemplo` da pessoa; sem exemplo, enfileira `CriarExemploJob` (nunca
  na requisição) e a espera (`GET /passeio`, recarrega a cada 2 s, desiste em
  ~90 s com "Tentar de novo"); sem nenhum tipo que o exemplo construa, volta à
  boas-vindas com aviso.
- **Passos:** `PasseioDoExemplo::PASSOS` (cliente, arte, pedido, painel), cada
  um com a parte do mapa e o texto. Quem não pode abrir a página do passo não o
  vê (`PasseioHelper#passos_do_passeio`).
- **Balão:** `layouts/_balao_do_passeio`, desenhado pelo `?passeio=N` da URL
  (sem estado no servidor): "Próximo" vai a `GET /passeio?passo=N+1`, que
  redireciona à página do passo; "Sair"/"Terminar" voltam à página sem o
  parâmetro. Nunca em parcial de broadcast.

## Os tours por página (6/6)

Decidido em 03/12/2026: cada parte do mapa pode ter `tour:` em
`config/mapa.yml` (lista de `texto` e, opcional, `alvo`, um seletor CSS que
fica destacado). Nesta etapa: Clientes, Artes, Pedidos, Estoque e Painel; as
outras partes entram depois, só com texto no mapa.

- **Quando abre:** sozinho na primeira visita à página (`User#tours_vistos`,
  lista de ids de partes; `TourHelper#tour_abre_agora?`), ou sempre que a
  pessoa clica no **"?"** do cabeçalho (`?tour=1`). Equipe só; cliente final
  nunca vê; nunca dentro do passeio (5/6b).
- **Balão:** `layouts/_tour_da_pagina` + `tour_controller.js` (passos no JSON
  da página). "Sair do tour" e "Terminar" fazem `POST /tours` (`parte`), que
  grava o visto (204; 422 para parte sem tour).
- **E2E:** `config.x.tours_automaticos` é falso no servidor do E2E (balão não
  cobre cliques de outros specs); `tours.spec.js` refaz o tour pelo "?".
