# Reestilização (visual novo com daisyUI)

Plano de mudança, escrito em 17/12/2026 ao fim da sessão de desenho. Nenhum
código do app foi alterado ainda: tudo abaixo foi desenhado em protótipos
locais. **Regra do Dione: desenho aprovado antes de mexer no código.** O
desenho da arte, da galeria e do corte está aprovado em linhas gerais; o que
ele pediu por último foi só este plano.

## 1. O que o Dione quer

- Trocar o esquema de cores e o tema (claro **e** escuro, confortáveis).
- Galeria e página da arte são o que mais incomoda hoje.
- Página da arte: **elemento principal no centro, informações ao redor, nos
  cantos** (referências: fichas de inseto do Behance e uma ficha de produto de
  roupa). Das referências vale só a composição, não as cores nem as fontes.
- Galeria: peças **sem cartões, em escala real** entre si (opção ao lado dos
  cartões).
- Usar **exatamente o CSS do daisyUI** (temas `light` e `dark` sem alteração) e
  só depois acrescentar o que é particular do Neajud.
- Controle de visualização da arte compacto (não pode ocupar espaço grande).
- Mostrar **preço por par** na arte, e o **DXF sobreposto à arte** quando
  houver, com **indicador claro quando não houver**.
- Página para **visualizar o corte** e os **cortes na galeria**.
- Largura: em tela cheia a página usa a largura toda (não centralizar antes
  de 1700 px sem avisar). A página da arte não pode ter rolagem no desktop.
- Pontos de fundo: só na vista "Escala real" da galeria. Ele pediu para
  desfazer o fundo pontilhado global ("misturou demais"); não repetir.
- Antes dessa série, valem as decisões do redesenho de celular/vendedor
  (memória `project-prototipo-visual`): sem "Urgente"/recado, selects em vez de
  texto livre, "Entrega" = o pedido saindo da empresa, laser dá baixa em
  pares/peças, uma lista "Pedidos" e um "Novo pedido". **Essa parte (vendedor)
  é uma série à parte**, depois desta.

## 2. Onde está o protótipo (não vai para o git)

`tmp/proto-real/` (ignorado pelo git, **tem dados e imagens reais de clientes:
não publicar em serviço externo**):

| Arquivo | O que é |
|---|---|
| `galeria-daisy.html` | galeria: abas Artes/Cortes, cartões paginados, "Escala real" com zoom, filtros |
| `arte-daisy.html#<índice>` | página da arte: partes, abas Arte / Arte + DXF / Escala real, preço por par, ficha, cobertura do corte |
| `corte-daisy.html#<id>` | página do corte: Tamanho / Grade sobreposta / Arquivo inteiro / Com arte |
| `index.html` | primeira versão "só Evil Martians" (descartada, serviu para a composição) |
| `dados.js`, `extra.js`, `cortes.js`, `img/`, `dxf/`, `cortes/` | dados reais lidos do banco de desenvolvimento (somente leitura) |
| `scripts/` | scripts que extraíram os dados (`extrai.py`, `cortes.rb`, `cortes2.rb`) e capturas de tela |

Servir: `cd tmp/proto-real && python3 -m http.server 3055 --bind 127.0.0.1`.
Em 17/12 havia um servidor assim rodando na porta 3055 (pid 305059, iniciado
nesta sessão): **encerrar por porta/pid** quando terminar (nunca `pkill -f`).
Os protótipos carregam daisyUI e Tailwind por CDN (só para o desenho).

A versão visual intermediária (3 variações A/B/C) está no canvas
https://claude.ai/artifact/HTgv26q7cdLBPZZ7AMK2h1 (dados inventados) e serve só
de histórico.

## 3. Decisões de desenho já tomadas

- **Temas:** `light` e `dark` do daisyUI, sem alterar variáveis. Particulares do
  Neajud entram num bloco separado (hoje só a cor do contorno do DXF,
  `--color-error`).
- **Composição da arte (desktop, sem rolagem):** faixa superior (identidade à
  esquerda, status e ações à direita); coluna esquerda = partes (com selo
  DXF/sem DXF e filtro de grade); centro = palco com barra de uma linha
  (◄ parte ► e abas); coluna direita = outras artes + preço por par; base =
  ficha, andamento, cobertura do corte. No celular: arte primeiro, resto
  empilhado, `dock` embaixo.
- **Componentes daisyUI usados:** navbar, breadcrumbs, menu, join, tabs, card,
  badge, alert, stat, steps, table, select, input, range, toggle, tooltip,
  progress, dock, swap (tema), status.
- **Galeria:** `Cartões` (paginados, 24) e `Escala real` (peças em proporção,
  fundo pontilhado, zoom); abas `Artes | Cortes`; selos DXF / sem DXF / preço.
- **Régua:** comprimento escolhido pela escala (0,5 a 50 cm, ocupando até 30%
  do palco). "Escala real" é relativa entre as peças, não 1:1 com a tela.

## 4. O que os dados reais mostraram (resolver ou decidir antes/durante)

1. **Estampa de "Lateral" usa o DXF do cabedal** (`corte_via_molde`) e fica
   girada 180° sobre o contorno; `Arquivo#giro` é `nil` no banco. Investigar:
   erro de vínculo ou falta de rotação? Isso decide se a sobreposição "Arte +
   DXF" vale para laterais.
2. Prévias **brancas** de PINDOBAÇU e ARCOVERDE no sistema (arte vazia?).
3. Muitos cortes **"Sem molde"** na ficha (vínculo é por `arquivo_moldes`);
   vários tamanhos **sem perímetro medido**.
4. **Custo por par** quase sempre "incompleto" (impressão R$ 0,00 por falta da
   metragem); só 15 das 47 artes de calçado têm molde com tamanhos.
5. **6 de 14 cortes** não são usados por nenhuma arte.
6. Muitas artes "Sem cliente".
7. O andamento (Arte pronta → Enviada → Aprovada → Em produção) do protótipo é
   **ilustrativo**: ligar aos estados reais (aprovação do cliente, pedido).
8. A arte "39" é uma montagem inteira, não uma peça.

## 5. Abordagem técnica

Estado atual: Rails 8.1, **Propshaft + importmap**, `stylesheet_link_tag :app`
(todo `app/assets/stylesheets/*.css`, ~4 mil linhas só em `application.css`,
cores escritas direto, sem variáveis), sem Tailwind, sem Node no build.

- **daisyUI 5 exige Tailwind 4.** Instalar sem Node (`tailwindcss-rails` ou o
  binário avulso do Tailwind + `daisyui.mjs`). **Dependência nova: justificar no
  PR** (AGENTS.md) e conferir o build no CI e no deploy (Kamal).
- **Convivência com o CSS antigo (risco principal).** O Tailwind 4 usa camadas
  CSS; CSS antigo fora de camada vence o daisyUI. Opções a validar em um
  *spike* no PR 0: (a) importar Tailwind **sem o preflight** (`theme` +
  `utilities`) e daisyUI; (b) pôr o CSS antigo em `@layer legacy` abaixo dos
  componentes; (c) `prefix` no Tailwind e escopo por classe de página. Escolher
  a que não muda nenhuma tela ainda não migrada.
- **Tema escuro só em páginas migradas.** O CSS antigo tem cores fixas; páginas
  não migradas ficam com `data-theme="light"` fixo. O botão claro/escuro só
  aparece (e o tema do usuário só vale) onde a página já é daisyUI. Guardar a
  escolha por usuário (ou cookie) e usar `prefers-color-scheme` como padrão,
  sem "piscar" ao carregar.
- Seguir as regras de `AGENTS.md`: nada de reescrita nem troca de framework de
  frontend, sem `default_scope`, uuid em URLs, `visiveis(...)`, `.ativos`, e o
  checklist de nova ação de controller (permissão, linha em
  `spec/requests/permissoes_spec.rb`, E2E). Ler `docs/codigo/frontend.md`
  (formulários aninhados, Turbo Stream com alvos sempre no DOM, Stimulus).
- **Nada de processamento pesado na requisição.** O DXF em SVG já existe por
  tamanho (`tamanho_previews/N.svg`, em mm) e o preview geral; servir esses
  arquivos por rota própria com permissão e cache.
- **Desempenho da galeria** (hoje ~246 consultas e 86 requisições): paginar,
  miniaturas leves (webp ~400 px) geradas no job do preview, `loading="lazy"`,
  `includes` nas associações; medir antes e depois.

## 6. Série de PRs proposta (um estágio por PR)

0. **Base técnica (spike + instalação).** Tailwind 4 + daisyUI sem Node,
   estratégia de convivência escolhida, `data-theme` fixo `light` nas páginas
   antigas. Nenhuma tela muda. Teste: build no CI, E2E inteiro verde.
1. **Cabeçalho e responsivo.** `navbar`, menu, avatar, `dock` no celular,
   troca de tema (só nas páginas migradas), contêiner largo (largura cheia).
1b. **Navegação** (decidida em 18/12/2026, antes da Galeria). Seis grupos no
   cabeçalho (Hoje, Artes, Pedidos, Cadastros, Materiais, Administração),
   montados por `MenuPrincipal` só com o que a função abre; menus suspensos
   do daisyUI (`d-dropdown` + `d-menu`, abrem por foco, sem JS); no celular
   o painel mostra os grupos abertos e o `d-dock` traz até 3 atalhos por
   função (`config/navegacao.yml`, `DockPorFuncao`: o primeiro perfil que a
   função cumpre) mais "Menu". O login do time cai em **Hoje** (Painel);
   `root` segue sendo a Galeria. Rótulos em português (Clientes, Peças,
   Materiais, Movimentos). Regra: usar componentes do daisyUI; CSS próprio
   só onde o componente não resolve (`cabecalho.css`). Fica para depois:
   editar os atalhos do dock pela tela de Funções.
2. **Galeria** (`arquivos#index`): abas Artes/Cortes, cartões, escala real,
   filtros, paginação e **desempenho** (miniaturas, consultas).
   2a (#289) visual; **2b** desempenho: o cartão guarda por renderização o que
   lê mais de uma vez da arte (`partes_da_arte`) e a página carrega de uma vez
   os arquivos ativos de todas as artes (`carrega_arquivos_das_artes`);
   miniatura WebP 400 px (`MiniaturaDaPrevia`, `preview?tamanho=miniatura`,
   `bin/rails miniaturas:gerar` para as antigas). Medição em dev (24 cartões):
   246 → ~200 consultas. Achados: o dev infla cada consulta (`verbose_query_logs`
   limpa o backtrace, até as em cache), então a métrica é o número de consultas;
   o selo de pendências do menu (`PendenciasAbertas`, ~45 consultas e ~120 ms
   com 5 pedidos) pesa mais que a Galeria e roda em **toda** página da equipe:
   fica para um PR próprio.
   **2c** escala real (`?view=escala`, terceiro botão ao lado de Grid/List):
   cada arte mostra sua **maior peça com medida** (largura em cm =
   `medidas_mm`, de pixels ÷ DPI) com um zoom só para todas (px/cm, 3 a 12,
   guardado no navegador, `escala_real_controller.js`); 48 por página;
   peça sem DPI ou com prévia SVG (DXF) vai para "Sem medida", não entra na
   escala (evita tamanho inventado). Pontos de fundo só nesta parede. A
   miniatura tem 400 px: no zoom máximo uma peça muito larga amplia a imagem.
   Sem seleção em lote nesta vista.
3. **Arte** (`arquivos#show` de arte): composição, abas, partes, ficha,
   andamento real, preço por par (`ver_valores`), régua, escala real.
   3a sem DXF (feito: `_palco_da_arte`, só para arte de categoria "artes";
   lista **Partes** à esquerda com miniatura, tamanho e lado, que leva ao
   arquivo; palco com abas daisyUI Arte | Escala real, esta com uma peça por
   parte, o maior arquivo medido, mesmo zoom da galeria (`pecas_da_arte_em_escala`).
   O que edita (formulários, aprovação, versões) **não mudou** e fica abaixo
   do palco; a página ainda rola).
   **3a-2** (feito): a página da arte usa até 1700 px (`content_for :largura`
   → `main.main--larga`); faixa de identidade (título, "← Galeria", botão
   **Gerenciar**), grade Partes | palco | Ficha (resumo: versão em uso,
   dimensões, cor, tempo) cabendo em 900 px de altura sem rolar. Tudo o que
   edita (foto do tênis, formulários, aprovação, versões, upload) vai para o
   painel `#gerenciar-arte`, **renderizado e só `hidden`** (Turbo Streams e
   E2E precisam dos alvos no DOM); `gerenciar_controller.js` guarda a escolha
   em `localStorage` (`neajud.gerenciar-aberto`) e impede que o morph reabra
   o painel fechado. O runner do E2E já abre o painel (init script); o teste
   do padrão fechado está em `artes-arquivos.spec.js`. **Fica para 3a-3:**
   andamento real, preço por par e régua nos cantos;
   3b **Arte + DXF** (rota do SVG do tamanho, indicador
   "sem DXF", cobertura do corte) depois de decidir o item 4.1.
4. **Corte** (`arquivos#show` de corte): tamanhos, grade sobreposta,
   arquivo inteiro, com arte, metragem por peça.
5. (série à parte) **Vendedor / celular**: ver memória `project-prototipo-visual`.

Cada PR: RSpec (todo método público), E2E do fluxo, linha em
`e2e/areas.yml` e `E2E_SPECS`, `bin/pre-commit`, e relatório curto no fim.

## 7. Perguntas em aberto para o Dione

- O **Atendimento** vê valores (preço por par)? Hoje exige `ver_valores`.
- Incidente trava a etapa ou só avisa? (série do vendedor)
- Como resolver o item 4.1 (laterais com DXF do cabedal, giro)?
- Persistir o tema por usuário (coluna) ou por navegador (cookie)?
- Aceitar a dependência Tailwind + daisyUI (e o custo de convivência por
  várias telas) ou limitar o daisyUI a tokens e componentes isolados?
- Limitar a largura em telas acima de 1700 px? (o protótipo limita)

## 8. Como retomar em uma sessão nova

1. Ler este arquivo e a memória `project-prototipo-visual`.
2. `git checkout main && git pull`; conferir `git status` limpo.
3. Se for conferir o desenho, subir o servidor do protótipo (seção 2) e
   encerrá-lo no fim, por porta.
4. Começar pelo PR 0 (spike) em branch `add/daisyui-base`; só depois mexer em
   telas. Não usar `bin/subir-servidores` antes de ter algo para testar.
