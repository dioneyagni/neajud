# Neajud — Instruções de Implementação

Atualizado em 30/09/2026

## Contexto e visão

O Neajud evolui de um app Rails interno para um produto vendido como serviço: uma assinatura na nuvem que funciona completa sem instalar nada, com um servidor local opcional para trabalhar sem internet. Este documento orienta o agente de código, fase por fase.

**Para quem:** pequenas produções (gráficas, ateliês, sublimação, frequência, private label) com 4 a 10 usuários.

**A rede:** empresas diferentes trabalham sobre o mesmo catálogo de modelos. Uma sublimação e uma empresa de frequência usam a mesma base de calçado, e cada uma acrescenta sua própria camada. O catálogo compartilhado é o diferencial do produto.

**Princípios que valem para todas as fases:**

- Com servidor local, o trabalho do dia a dia nunca depende da internet.
- No plano local, os dados da empresa ficam no servidor local; a nuvem guarda identidades, licenças e o catálogo compartilhado.
- Nada é apagado fisicamente: exclusões são lógicas e reversíveis.
- Versões publicadas são imutáveis; mudanças geram novas versões e alertas, nunca substituições silenciosas.
- O que é cobrado (nuvem, atualizações) é controlado nos servidores do Neajud, não na máquina do cliente.

## Glossário e modelo de domínio

O domínio tem duas camadas: o catálogo compartilhado entre empresas e a camada privada de cada empresa e seus clientes. Tamanhos existem sempre número a número; o agrupamento acontece nos cortes.

```mermaid
flowchart TD
    P[Produto<br/>ex: Tênis] --> M[Modelo<br/>categoria: Jogging JGG]
    M --> MO[Molde do cliente<br/>ex: 002-TNS Furado]
    MO -. variação de .-> MO0[Molde de base<br/>ex: 001-TNS]
    MO --> PA[Parte<br/>lateral, língua, palmilha]
    PA --> C[Corte<br/>arquivo que atende tamanhos]
    C --> A[Arte<br/>uma por corte + referência + nome,<br/>um arquivo por tamanho]
    A -. marcada com .-> R[Referência + Nome<br/>ex: 20 · Bluey Azul]
    E[Estampa<br/>foto, recorte, PDF] --> A
```

Produto, Modelo e Molde são obrigatórios para organizar; de Produto a Corte é catálogo. Referência e Nome são marcações que agrupam as artes de um molde. Estampa e Arte são privadas da empresa e do cliente. Exemplo real (MKS): Tênis › Tenis [TNS] › molde 001-TNS (e as variações 002-TNS Furado e 003-TNS Velcro) › Lateral, Língua › cortes › artes marcadas "20 · Bluey Azul".

Definido em sessão (29/09/2026); a mesma nomenclatura serve para roupas e acessórios no futuro.

| Termo | No código hoje | Definição |
| --- | --- | --- |
| Produto | não existe | Categoria ampla, obrigatória: calçado, camisa, banner (lista oficial na Etapa 1.1, 3/5). Tem a grade de tamanhos individuais |
| Modelo | `Molde` (vira `Modelo` na Etapa 1.1) | Categoria de estilo, obrigatória, com abreviação: Jogging [JGG], Tenis [TNS], Flip Flop, Slide |
| Molde | `Modelo` (vira `Molde` na Etapa 1.1) | Forma de um cliente, obrigatória. Código fixo `NNN-ABR` (número sequencial por cliente, somando todas as categorias, + abreviação do modelo) e sufixo livre opcional ("002-TNS Furado"). Pode ser variação de outro molde |
| Referência | não existe | Agrupador opcional de artes dentro de um molde (ex: 19, 20, Fuel, Elite). Escolhida num select com "criar nova". Não mexe em partes nem cortes |
| Nome | não existe | Texto da arte que agrupa as artes de uma mesma estampa/cor dentro da referência (ex: "Bluey Azul"). Substitui a ideia de "cor" |
| Parte | `Peca` | Pedaço do produto: lateral, língua, correia, cabedal, knit |
| Tamanho | `Tamanho` | Unidade individual da grade do produto: 33, 34, 35...; P, M, G são rótulos de agrupamento no corte ou a grade própria do DTF |
| Corte | `Arquivo` corte (DXF) + `Tamanho` | Arquivo de uma parte que atende um conjunto de tamanhos, com um tipo de grade (Par, Ímpar, P/M/G, Furada) e rótulos (29-30, P) |
| Estampa | não existe | Material de origem do cliente: foto, recorte, arquivo, PDF de instruções |
| Arte | `Arquivo` arte | Arquivo de produção derivado da estampa; uma por corte + referência + nome |
| Etiqueta DTF | não existe | Arte sem corte, numerada (`DTF-863`), com grade P/M/G ou numérica; cada tamanho tem a medida do arquivo |
| Estampa corrida | não existe | Módulo que o RIP repete ao longo do tecido (`CR-4114`); pedida em metros lineares sobre um material |
| Cor lisa | não existe | Cor desenvolvida para casar com um material de referência (`Amarelo v42`), com a família reconhecida pelo tom do arquivo; material e cliente opcionais; pedida em metros como tecido liso |
| Processo | não existe | Tipo de trabalho da empresa: sublimação, frequência, bordado, silk |

**Regras do domínio** (respondidas uma a uma com o dono em 29 e 30/09/2026):

*Catálogo oficial e molde*

- Produto, Modelo (categoria, com abreviação) e a grade de tamanhos são **fixos, oficiais do Neajud**, iguais para todas as empresas (é o que garante a paridade entre elas e o compartilhamento da Fase 9). São configurados numa área de super-admin do Neajud, a mesma dos preços dos planos (Fase 7); até ela existir, a lista vem junto com o sistema, mantida pelo Neajud. A empresa não cria nem edita categorias; pede ao Neajud. Cada categoria pertence a um único produto, com abreviação única.
- O molde pertence a um cliente e escolhe **o intervalo da grade** que usa (ex: 001-TNS do 24 ao 34). As **partes são do molde**: cada forma tem as suas.
- Código do molde `NNN-ABR`: o número é sequencial por cliente, somando todas as categorias, e **nunca é reutilizado** (nem depois de excluir). O número é fixo; a abreviação acompanha a categoria (movido para Jogging, o 002-TNS vira 002-JGG). Sufixo livre ("Furado").
- Mudou o corte de uma parte (um detalhe, um furo, um velcro): é um novo molde, **variação de outro** (campo único `variacao_de`; na Fase 5 ele ganha a versão da base). Até a herança da Fase 5, um corte que serve a vários moldes (a Língua do 001, 002 e 003-TNS) continua ligado a todos eles, como hoje.
- O corte é o mesmo e muda só a arte: é outra referência ou outro nome, nunca outro molde.

*Referência, nome e arte*

- **Cada molde tem as suas referências** (o "20" do 001-TNS e o "20" do 002-TNS são registros diferentes). O mesmo nome em clientes diferentes são produtos diferentes.
- **Uma arte por molde + referência + nome**, sem exceção, com **um arquivo por parte × tamanho** (decidido em 02/10/2026; antes era "uma arte por corte", uma por parte). Ex: "001-TNS · 19 · BLUEY PTO" tem o Lateral e a Língua, cada um nos seus tamanhos (hoje muitas só têm o 30; com o tempo, terão todos). Trocar um arquivo é subir uma nova versão dele. Na galeria aparece um card por arte, e a página dela lista os arquivos por parte e tamanho, para baixar. Assim o pedido (Etapa 1.2, 3/3) aponta para uma arte só e acha nela a parte e o tamanho, sem depender de os nomes das partes baterem.
- **Piloto e produção** (decidido em 05/10/2026): cada parte de uma arte tem **um piloto** — o arquivo editável e pesado (ex: um TIF de 78 MB com camadas) — e a sua **grade de produção**, os arquivos leves do dia a dia. Um arquivo com as duas partes juntas é raro e fica de fora (o piloto sempre tem parte). O piloto **entra na foto da aprovação**: uma versão nova dele volta a arte para "não enviada" (mudar o piloto deve mudar a produção), e os arquivos de produção daquela parte feitos antes dessa versão ficam marcados "anterior ao piloto atual" até ganharem versão nova (só aviso). O piloto não conta como "arte repetida" do arquivo de produção do mesmo tamanho; na arte repetida, além de "tornar nova versão", há "tornar o piloto desta parte".
- **Pedido de amostra usa o piloto** (decidido em 05/10/2026, para a Etapa 1.2, 3/3): a decisão é **por arte dentro do pedido**, automática pelos tamanhos — uma arte pedida só no tamanho do piloto, sem arquivo de produção nesse tamanho, vai com o piloto ("piloto (amostra)" na produção); havendo o arquivo de produção, ele vai; com mais tamanhos, só produção (o que faltar é pendência).
- **Juntar e separar à mão** (decidido em 02/10/2026): na conferência do upload e na página da arte. Na página, "trazer outras artes para esta" (decidido em 05/10/2026): cards com a prévia de cada arte e um filtro por nome, marcando várias de uma vez (da página do P, marcar o M e o G); os arquivos delas passam a esta e adotam o molde, o cliente, a referência e o nome dela; recusado, sem mover nenhuma, se mudaria o molde ou o cliente de um arquivo. "Separar" tira um arquivo para uma arte sozinha. Uma arte com o mesmo molde, referência e nome noutra arte é sugerida, com a prévia, para trazer. Cada arquivo da lista mostra a sua miniatura.
- **Aprovação do cliente por arte** (decidido em 02/10/2026): um envio e um registro valem para a arte inteira, guardando as versões de cada arquivo naquele momento. Uma versão nova de um arquivo aprovado volta a arte para "não enviada" ("alterada depois da aprovação"); uma parte ou tamanho acrescentado depois **mantém** a arte aprovada, com o arquivo novo marcado "depois da aprovação". Feito na Etapa 1.2 (2/3, parte 2), em 05/10/2026: a aprovação guarda a versão em uso de cada arquivo ("foto"); só a mais recente conta, e enquanto os arquivos que ela viu mantêm aquelas versões; o card da galeria mostra o selo.
- **Agrupamento no upload** (decidido em 30/09/2026, o mesmo para artes, etiquetas DTF, estampas corridas e cores): arquivos de um mesmo envio com o mesmo nome, tirando parte, tamanho e medida, viram uma arte só, com a parte e o tamanho lidos do nome. O **número do começo é a referência e separa artes** (decidido em 02/10/2026: "20-BLUEY AZUL" e "41-BLUEY AZUL" são artes diferentes; no DTF, desde o 2.5c (13/10/2026), o número do começo não separa: o "863/864/865-ARCOVERDE" era a numeração à mão, uma por tamanho, e num envio de Etiqueta DTF vira uma etiqueta só). Antes de salvar, uma tela mostra o agrupamento ("ARCOVERDE: P, M, G") para separar, juntar ou trocar o tamanho. Depois, dá para acrescentar um tamanho pela página da arte.
- Nome completo da arte, calculado e nunca gravado: `código do molde_referência_nome_parte_tamanho`, ex: `001-TNS_19_Bluey Azul_Lateral_29-30`. Com acento na tela; **sem acento no arquivo baixado**. Peças vazias são puladas; o nome original do upload continua guardado.
- O Nome é pré-preenchido a partir do arquivo ("19-BLUEY PTO" → "BLUEY PTO"), com sugestões dos nomes já usados na referência, comparados sem maiúsculas, acentos e ç/c.

*Tamanhos e grade*

- Tamanhos são sempre individuais. O agrupamento é definido na **organização do DXF**: cada tamanho do corte declara os números que atende e tem um rótulo, que é o que entra no nome da arte (o par "29-30"). O corte tem um **tipo de grade** (decidido em 30/09/2026):
  - **Par**: pares que terminam em número par (29-30, 31-32);
  - **Ímpar**: pares que terminam em número ímpar (30-31, 32-33);
  - **P/M/G**: rótulos (PP, P, M, G, GG, XG), cada um dizendo os números que atende;
  - **Furada**: faixas irregulares com nome descritivo (20-21, 24-25-26, 30, 31-32-33-34), de onde o sistema lê os números atendidos; o rótulo é opcional e, sem ele, vale o nome.

  O sistema deduz o tipo pelo nome dos tamanhos ("34-35", "P", "24-25-26") ou pela quantidade e sequência deles (de 2 em 2 terminando em par = Par; em ímpar = Ímpar) e já preenche os campos; em P/M/G e Furada, uma coluna de rótulo entra antes do campo de tamanho. Se não deduzir, a pessoa escolhe o tipo e preenche.
- **P/M/G sem padrão travado**: num corte (ex: o Knit de um slide), cada molde define quais números o P, o M e o G atendem. P/M/G também é uma **grade própria** nos trabalhos sem corte (DTF), em que cada tamanho é uma medida largura × altura lida do arquivo.
- Os cortes de cada parte cobrem **o intervalo do molde**, sem buracos nem sobreposição. Isso é um **aviso, nunca um bloqueio** (decidido em 01/10/2026).
- O pedido de calçado entra sempre por tamanho individual; a produção encontra o corte que atende aquele tamanho e, dele, o arquivo da arte naquele tamanho. Sem esse arquivo, o pedido não confirma (pendência).

*Trabalhos sem corte (decidido em 30/09/2026; todos entram no beta, Fase 2)*

- **Etiqueta DTF**, **estampa corrida** (contínuo) e **cor lisa** não têm molde nem corte. Os dois primeiros têm a marcação **"entra no catálogo"**: desmarcada (padrão), o trabalho é só do cliente dele, que é obrigatório; marcada, fica aberto a todos os clientes da empresa (a "coleção geral"), e o cliente passa a ser opcional. A cor lisa **entra no catálogo por padrão**.
- **Família da cor lisa, automática** (decidido em 30/09/2026): a pessoa sobe só o arquivo (com qualquer nome) e escolhe o material; o sistema mede a cor média (CMYK convertido pelo perfil ICC, como nas prévias) e acha a família pelo tom, com luminosidade e saturação separando bordô e marrom de vermelho e laranja, e branco, cinza e preto das cores. As famílias e as faixas são **fixas, do Neajud** (como o catálogo oficial). O nome sai sozinho, `Amarelo v43`: a sequência conta **por família, na instância**, sem olhar o material. Medido nas amostras: amarelos em 84–101°, laranjas em 42–48°, azul em 271°, bordô em 11° com luminosidade 24.
- **A cor medida em Lab, com o calibrador por foto em mente** (decidido em 12/10/2026, revendo a família pelo matiz HSL acima): cada cor lisa guarda a sua cor em **CIE Lab** (o CMYK do arquivo convertido pelo perfil ICC, com o ImageMagick que já existe); a família sai do matiz em **LCh** (as faixas medidas em HSL serão refeitas em LCh), e as cores se comparam pelo **ΔE2000** (Ruby puro, sem dependência nova). Ao subir uma cor, o sistema avisa **"já existe uma parecida"** (a cor e o ΔE), para não desenvolver a mesma cor duas vezes; a tela **"todas as cores"** mostra a cartela de ladrilhos (matiz × claridade) e a tabela. Opcional logo depois: a **impressão de teste numerada** (`T-000123`, grade de 5 × 7 variações em volta do alvo, gerada em TIFF CMYK), escolhida **a olho**, com os ajustes ("mais claro", "menos azul") como deslocamentos em Lab, rodadas e a receita final. O **calibrador por foto** completo (cartões com marcadores ArUco, perfil por impressora, medição pela câmera) fica para depois do beta, especificado em `docs/cor-lisa/calibrador-de-cor.md` (layouts em `docs/cor-lisa/cartoes-de-calibracao.html`): antes, um protótipo Python fora do app valida a precisão (ΔE 2–5) com os celulares e a luz da fábrica; no lugar do app Android, uma página do Neajud com o upload da foto pelo navegador do celular (os patches do cartão corrigem a luz e a câmera).
- A numeração que hoje é feita à mão passa a ser automática e nunca reutilizada: `DTF-863` (por etiqueta, compartilhado pelos tamanhos), `CR-4114` (estampa corrida) e `Amarelo v42` (variação por família de cor). Cada empresa começa do 1 (`DTF-1`, `CR-1`, `v1`); não há migração dos números atuais: o número antigo continua no nome original do upload, que é guardado e pesquisável.

*Arte e processo*

- A Arte tem um arquivo de origem (PSD, CDR, AI, PNG, TIFF, JPG) e saídas de produção (TIFF em ultra resolução e JPG compactado para bitmaps, PDF para vetores).
- Cada empresa acrescenta sua camada de processo sobre as partes do catálogo, referenciando a parte pelo UUID.

**Estampa ⇄ Arte (em definição):** as duas se correlacionam, mas podem funcionar juntas ou separadas. Uma arte pode existir sem estampa, e uma estampa sem artes. A ligação entre elas é opcional e o formato final ainda será decidido.

## Arquitetura alvo

A nuvem é o produto principal: qualquer cliente que assina usa o Neajud completo, sem instalar servidor. O servidor local é uma facilidade opcional para trabalhar offline, e o launcher facilita o acesso.

```mermaid
flowchart LR
    U[Usuários na rede<br/>navegador ou launcher] --> S[Neajud Server<br/>Rails, 100% offline]
    S -. conexão de saída,<br/>só com internet .-> C[Neajud Cloud<br/>neajud.com]
    X[Acesso remoto] --> C
```

| Componente | Repositório | Responsabilidade |
| --- | --- | --- |
| Neajud Server | `neajud` | Opcional, para trabalhar sem internet: roda num PC dedicado e atende a rede local |
| Neajud Cloud | `neajud-cloud` (novo, Rails separado) | Produto principal: hospeda o Neajud completo para quem assina, sem instalar nada. Também cuida de contas, perfis, licenças, pareamento, catálogo compartilhado, atualizações e acesso remoto aos servidores locais |
| Launcher | `neajud-launcher` (novo, Tauri) | Login, acesso à nuvem e aos servidores locais da conta, descoberta na rede via mDNS |

**Regras de arquitetura:**

- O servidor sempre inicia a conexão com a nuvem; nunca abre portas no roteador do cliente.
- A stack do servidor não muda: Rails 8, Hotwire, Stimulus, Importmap, SQLite, Solid Queue, Solid Cache, Solid Cable.
- Para quem tem servidor local, a nuvem não guarda cópia dos dados da empresa; o acesso remoto passa por um túnel até ele.
- A API entre servidor e nuvem é versionada (`/api/v1`) e aceita servidores de versões anteriores durante o prazo de adiamento de atualização.

**Dois planos, lançados em sequência (hospedado primeiro; local depois, junto com o launcher):**

- **Hospedado:** o cliente assina e usa em `neajud.com`, sem servidor próprio. Roda um Neajud Server por cliente na infraestrutura do Neajud.
- **Local:** opcional, para quem precisa trabalhar sem internet: o cliente instala a ISO num PC dedicado.

Os dois rodam o mesmo código e o mesmo formato de backup; migrar um cliente de um plano para o outro é restaurar um backup.

## Usuários e permissões

A conta é da pessoa; o acesso a cada empresa é um vínculo com uma função (editável pelo dono, 27/09/2026) e acessos extras.

**Pessoa, empresa e vínculo:**

- A conta é única, na Neajud Cloud, e pertence à pessoa.
- Um vínculo liga a pessoa a uma empresa com uma função e, se preciso, acessos extras. A mesma pessoa pode ser designer numa empresa, cliente de outra e dona da própria.
- Qualquer pessoa pode criar uma empresa, que começa no teste grátis.
- O login acontece na nuvem; a pessoa escolhe a empresa e é enviada à instância dela já autenticada. O servidor local mantém cópia dos vínculos da sua empresa para login offline.

**Dono e admin:**

- **Dono:** responsável pela conta. Cuida de plano, pagamento e licença; transfere a posse ou encerra a empresa; libera o acesso do suporte e é notificado dele; restaura excluídos; nomeia e remove admins. Toda empresa tem pelo menos um dono, e pode ter mais de um. Nenhum admin remove ou bloqueia um dono.
- **Admin:** administra o dia a dia: usuários, perfis, configurações, catálogo e aprovação de atualizações. Não mexe em cobrança, não encerra a empresa, não restaura excluídos.
- Se a empresa ficar sem dono acessível, a recuperação é feita pelo suporte, com verificação de identidade.

**Atualizado em 27/09/2026 — funções editáveis pelo dono.** Os perfis fixos abaixo viraram o **ponto de partida** de uma política que o dono edita na tela Funções: uma grade área × função com os níveis — / Ver / Editar / Excluir (cada nível inclui os anteriores), mais ações especiais. O dono também cria funções novas (no chão de fábrica, vários funcionários usam a mesma função). Cada pessoa tem **uma função**, e pode receber **acessos extras** que só aumentam o que a função dá. A Lixeira entrou como área (— / Ver / Restaurar), liberada pelo dono a quem ele quiser. O dono tem tudo e sua função não é editável; editar funções é só do dono. Evolução prevista: agrupar funções por **setor**. Motor próprio (sem Oso, cuja política fica num serviço externo, nem Action Policy, cujas regras ficam em código); se as regras por registro crescerem (cliente final), o motor pode mudar por baixo da classe `Autorizacao`.

**Funções padrão** (o ponto de partida da grade, que o dono edita; empresa de uma pessoa só tem o dono com tudo):

| Ação | Dono | Admin | Atendimento | Designer | Produção | Cliente final |
| --- | --- | --- | --- | --- | --- | --- |
| Criar e editar pedidos | ✓ | ✓ | ✓ |  |  |  |
| Ver pedidos | ✓ | ✓ | ✓ | ✓ | ✓ | só os seus |
| Cadastrar clientes | ✓ | ✓ | ✓ |  |  |  |
| Criar estampas e artes | ✓ | ✓ | ✓ | ✓ |  | envia material |
| Catálogo (moldes, partes, cortes) | ✓ | ✓ |  | ✓ |  |  |
| Baixar saídas de produção | ✓ | ✓ |  | ✓ | ✓ |  |
| Atualizar status da produção | ✓ | ✓ |  |  | ✓ |  |
| Aprovar arte | ✓ | ✓ | ✓ | ✓ |  | ✓ |
| Compartilhar com outras empresas | ✓ | ✓ | ✓ | ✓ |  |  |
| Gerenciar usuários | ✓ | ✓ |  |  |  |  |
| Cobrança e plano | ✓ |  |  |  |  |  |
| Restaurar excluídos | ✓ |  |  |  |  |  |

Um perfil Financeiro não é mais uma decisão pendente: com as funções editáveis, o dono cria essa função quando precisar.

**Cliente final:** vínculo do tipo cliente. Vê apenas os próprios pedidos, estampas e artes; envia material e aprova artes. Pode criar a própria empresa a partir da conta, entrando no teste grátis.

**Aprovação de arte:** é um registro formal e não bloqueia a produção. Guarda quem aprovou, quando e qual versão, distinguindo dois casos:

- "Aprovada pelo cliente no sistema", quando o próprio cliente aprova;
- "Aprovação registrada por [nome], cliente aprovou por [canal]", quando a equipe registra, com o canal informado e anexo opcional.

O pedido mostra o estado de cada arte: aprovada, aguardando aprovação ou produzida sem aprovação.

**Suporte do Neajud:** acima de todas as empresas, via painel de suporte e impersonação (Etapa 7.2). O acesso está declarado nos termos de uso, fica registrado e o dono é notificado.

## Regras para o agente

O AGENTS.md do repositório continua valendo; estas regras se somam a ele.

**Processo:**

1. Uma fase por vez, e dentro dela uma etapa por PR. Features grandes viram séries encadeadas (1/N, 2/N), como já é feito.
2. Antes de mudar código: localizar o existente, entender, reutilizar. Ao terminar: rodar `bin/rspec`, `bash bin/e2e`, RuboCop, Brakeman e `bin/check-residues`.
3. Ao fim de cada etapa: listar arquivos alterados, explicar o que mudou, informar os testes executados e os problemas encontrados, e aguardar validação humana. O merge é sempre humano.
4. Commits no padrão Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`), porque as notas de versão serão geradas a partir deles.
5. Toda migração que transforma dados roda sobre uma cópia (`bin/dev-backup`) e tem rollback testado.

**Não fazer:**

- Não reescrever a aplicação nem trocar o frontend (sem React, Vue ou similares).
- Não usar `default_scope` para esconder registros excluídos.
- Não apagar registros fisicamente, exceto na anonimização de dados pessoais.
- Não processar PSD, TIFF, AI, EPS ou PDF dentro do request web.
- Não adicionar dependências sem justificar no PR.
- Não criar abstrações antes de existir um segundo uso real.

## Ordem de execução

A nuvem é lançada primeiro; o servidor local sai depois, junto com o launcher (Tauri). As fases estão numeradas na ordem em que devem ser feitas.

| Fase | O quê | Por quê nesta posição |
| --- | --- | --- |
| 0 | Fundações | Caro mudar depois que houver dados de clientes reais |
| 1 | Modelo de domínio | Idem: renomear, UUID e tamanhos individuais antes dos dados reais |
| 2 | Pronto para o beta | O que o chão de fábrica precisa no primeiro dia, incluindo DTF, estampa corrida e cor lisa; não depende da nuvem |
| 3 | Operação na nuvem | O produto principal é o plano hospedado; montada logo antes do beta, para não manter infraestrutura sem cliente (ordem trocada em 30/09/2026) |
| 4 | Lançamento beta | 2 ou 3 clientes, começando pela sublimação |
| 5 | Catálogo versionado com herança | Acrescentado sem migração destrutiva sobre as colunas da Fase 1 |
| 6 | Estampas e Artes | Depois do beta |
| 7 | Nuvem: contas, cobrança e suporte | Quando houver mais clientes |
| 8 | Servidor local e launcher | Lançados juntos, depois da nuvem |
| 9 | Rede de produção (compartilhamento entre empresas) | Depende do catálogo versionado e da nuvem |

Regra de prioridade: fazer agora tudo que é caro mudar depois que houver dados de clientes reais; adiar o que pode ser acrescentado sem migração.

## Fase 0 — Fundações

Antes de qualquer recurso novo, corrigir o que conflita com as decisões deste documento.

**Etapa 0.1 — Higiene do repositório.** Tornar o repositório privado (feito em 26/09/2026), atualizar o README com o domínio real do sistema (feito no PR #98) e adicionar `test-results/` ao `.gitignore` (feito em 26/09/2026). Etapa concluída.

**Etapa 0.2 — Auditoria.** Sem alterar código, produzir `docs/current-state.md` com: models, controllers, services, jobs, rotas, autenticação, uso de UUID por entidade, exclusões físicas existentes e onde o processamento de arquivos roda. Marcar o que é específico de sublimação e o que é estrutura genérica do catálogo. Concluída em 26/09/2026: `docs/current-state.md`.

**Etapa 0.3 — Processamento em fila.** O upload hoje roda o `ArquivoProcessingJob` inline no POST. Passar para Solid Queue, com a interface mostrando o estado (na fila, processando, pronto, erro) via Turbo Streams. Ajustar os specs E2E para esperar o estado final. Concluída em 26/09/2026 (upload, nova versão e "Enviar arquivo"; em desenvolvimento e no E2E a fila e o cable rodam como na produção: Solid Queue no Puma e Solid Cable).

**Etapa 0.4 — Exclusão lógica.** Substituir exclusões físicas — hoje todas as rotas DELETE apagam de verdade: arquivos (incluindo o destroy em lote), clientes, modelos, moldes, peças, pedidos e a remoção de item de pedido — por:

- colunas `deleted_at`, `deleted_by_id`, `restored_at`, `restored_by_id`;
- escopos explícitos (a gem `discard` ou equivalente), sem `default_scope`;
- registro excluído continua visível onde já foi usado (pedidos, relatórios), com o selo "excluído em";
- validação no model que impede associar registro excluído a registros novos;
- restauração permitida só ao dono da empresa.

Concluída em 26/09/2026. Decisões desta etapa:

- **Onde entra:** arquivos (inclusive o lote), clientes, modelos, moldes, peças e pedidos vão para a lixeira (`/lixeira`), que lista tudo com o botão Restaurar. Remover um item ou zerar uma grade de um pedido em **rascunho** continua físico: é edição em andamento, e o pedido inteiro é que vai para a lixeira.
- **Sem cascata:** excluir um cliente, modelo ou molde não mexe no que depende dele (antes, excluir um cliente apagava os modelos e o estoque dele). Os dependentes continuam e mostram o selo.
- **Nome repetido:** cadastrar um nome que está na lixeira é recusado com um aviso para restaurar, para não haver dois registros iguais depois da restauração.
- **Quem:** até a Etapa 0.5, quem excluiu ou restaurou fica registrado pelo IP em `exclusao_logs`; `deleted_by_id` e `restored_by_id` já existem e ficam vazios até haver usuários. Até lá qualquer pessoa restaura; a 0.5 restringe ao dono.
- **Arquivos em disco:** ficam, para que pedidos e restaurações continuem com as prévias. Apagar de vez (esvaziar a lixeira) fica para quando houver necessidade.
- **Pedido em rascunho** que usa uma arte ou um corte na lixeira não pode ser confirmado (nova pendência "está na lixeira"). Um pedido na lixeira continua abrindo, mas fica congelado até ser restaurado.
- Escopos próprios (`Excluivel`: `ativos`/`excluidos`, `excluir!`/`restaurar!`) em vez da gem `discard`, sem dependência nova; nenhum `default_scope`.

**Etapa 0.5 — Autenticação e perfis.** Se não existir, implementar login local (gerador de autenticação do Rails 8, com `bcrypt`) e perfis: os perfis fixos da seção Usuários e permissões, combináveis no mesmo vínculo. Modelar desde já pessoa e vínculo (pessoa × empresa × perfis) e o registro de aprovação de arte, prevendo a ligação com a conta na nuvem (`cloud_user_uuid` opcional).

Dividida em quatro PRs (decidido em 27/09/2026; eram três, a política editável dividiu o antigo 2/3):

- **1/3 — Login e modelo de acesso** (concluída em 27/09/2026): login por e-mail e senha; `User` (a "pessoa" do plano; o nome em inglês foi escolhido para seguir o gerador do Rails), `Empresa` (uma por instância) e `Vinculo` com perfis; primeiro acesso por uma tela de configuração que cria a empresa e o primeiro dono e depois se fecha; os registros de autoria passam a guardar o usuário (além do IP). Sem recuperação de senha por e-mail: dono ou admin redefine (2/3); o e-mail vem com a conta na nuvem (Etapa 7.1).
- **2/4 — Política** (concluída em 27/09/2026): funções editáveis pelo dono (grade de níveis por área + ações especiais, criar e excluir funções), aplicadas no servidor (403) e na tela (menus e botões). As funções padrão (Dono, Admin, Atendimento, Designer, Produção) seguem a tabela acima.
- **3/4 — Usuários** (concluída em 27/09/2026): tela de usuários com função, acessos extras (só aumentam o que a função dá), senha provisória (a pessoa escolhe a própria no primeiro login), redefinir senha e desativar/reativar (nunca excluir). Regras: só o dono mexe em donos e dá a função Dono; ninguém dá mais acesso do que tem; a empresa sempre mantém um dono ativo; ninguém desativa a si mesmo. Qualquer pessoa troca a própria senha pelo nome no cabeçalho.
- **4/4 — Aprovação de arte** (concluída em 28/09/2026): registro formal pela equipe (canal, data, observação e anexo opcional — print ou PDF), por versão; nunca bloqueia a produção. **Só existe depois de "Enviar para aprovação"** (decidido antes do merge): sem envio, a arte não mostra selo nem botão; enviada, fica "aguardando" e pode ter a aprovação registrada; uma versão nova volta a "não enviada". Aparece na página da arte (estado + histórico, com cancelamento que fica registrado) e no pedido (selo em cada peça: aprovada, aguardando, ou "confirmado sem aprovação" em pedido confirmado), com "Registrar aprovação" dos dois lugares. Nova ação especial na grade: "Registrar aprovação de arte" (padrão: Admin, Atendimento, Designer). O antigo "Approve/Approved" das versões virou "Usar esta versão/Em uso". "Aprovada pelo cliente no sistema" chega com o cliente final.

Etapa 0.5 concluída em 28/09/2026.

- **Fora da 0.5:** o cliente final (vínculo ligado a um Cliente, tudo filtrado por ele) vira a Etapa 2.8, antes do beta; setores, depois.

**Etapa 0.6 — Trabalho pesado restante fora do request.** A auditoria (Etapa 0.2) achou, além do upload, trabalho pesado que ainda roda no request: o `MoldMatchService` (ImageMagick) ao escolher o modelo de uma arte, as prévias dos tamanhos na organização do DXF e a extração do DXF de um tamanho no primeiro download. Levar para o Solid Queue com o mesmo padrão da Etapa 0.3 (estado visível e atualização da tela por broadcast).

Dividida em três PRs (decidido em 28/09/2026), um por trabalho pesado, medidos no dev: comparação de moldes até 37 s; extração do DXF ~0,5 s por tamanho.

- **1/3 — Tamanho automático** (concluída em 28/09/2026): ao escolher o modelo, a busca roda na fila; a seção de tamanho mostra "Procurando tamanho…" e o tamanho aparece sozinho quando termina (atualização ao vivo, com consulta periódica de reserva).
- **2/3 + 3/3 — Preparar os tamanhos do corte** (juntas num PR, concluídas em 29/09/2026: a prévia e o DXF de cada tamanho saem da mesma extração): organizar o DXF e salvar as camadas só gravam a escolha; um job detecta de novo quando preciso, extrai o DXF de cada tamanho e gera a prévia. A página mostra "Preparando os tamanhos…" e se atualiza ao terminar. O download da produção usa o DXF já pronto; se pedirem antes, extrai na hora no mesmo lugar.

Etapa 0.6 concluída em 29/09/2026.

## Fase 1 — Modelo de domínio

A estrutura que é cara de mudar depois: nomes, identificadores e a forma como tamanhos e cortes se relacionam.

**Etapa 1.1 — Hierarquia.** Cinco PRs em série (decidido em 29/09/2026; revisto em 30/09/2026: a estrutura virou quatro PRs para a troca de nomes não carregar regras novas).

**Sem migração de dados (decidido em 30/09/2026):** o beta começa com o banco vazio e cada cliente sobe tudo de novo (clientes, moldes, cortes, artes, pedidos, estoque). As migrações da Fase 1 só mudam o esquema, sem preservar os dados atuais, que são amostras; antes de aplicá-las no desenvolvimento, `bin/dev-backup`.

- **1/5 — UUID em tudo.** Coluna `uuid` (única, gerada na criação) onde faltar, mantendo o ID inteiro como chave interna. Rotas e qualquer referência externa passam a usar o UUID. Nada muda na tela, só os endereços. Concluída em 30/09/2026: "referência externa" é tudo o que sai do servidor (URLs, JSON, valores de formulário), e o id inteiro responde 404; parâmetros com o sufixo `_uuid` (convenção no AGENTS.md).
- **2/5 — Troca de nomes.** O `Molde` atual (categoria) vira `Modelo` e o `Modelo` atual (forma do cliente) vira `Molde` em tabelas, colunas, classes, rotas, telas, JS e testes, com nomes intermediários na migração. Sem mudança de comportamento: os testes existentes, renomeados, continuam passando.
- **3/5 — Catálogo oficial.** Produto (com a grade de tamanhos individuais) e Modelo (categoria, com abreviação), vindos da lista oficial do Neajud em `config/catalogo_oficial.yml` (decidido em 30/09/2026): uuids fixos iguais em todas as empresas, carregada no deploy e no `db:prepare` por uma tarefa que pode rodar de novo sem duplicar; item que sai da lista vai para a lixeira; a empresa só vê, não edita; na Fase 7 a área de super-admin substitui o arquivo. Lista inicial:

  | Produto | Grade | Modelos |
  | --- | --- | --- |
  | Calçado | 18 a 46, número a número | Tenis [TNS], Jogging [JGG], Bota [BT], Calce Fácil [CLCF], Chuteira [CHT], Chinelo [CHN], Slide [SLD] |
  | Camisa | PP, P, M, G, GG, XG (numerações depois) | Camisa [CMS] |
  | Banner | sem grade (a medida vem com os trabalhos sem corte, Fase 2) | Banner [BNN] |

  O molde escolhe o intervalo da grade que usa. **As partes são só do molde**: a categoria deixa de ter peças; as Peças continuam uma lista da empresa (Lateral, Língua…), e cada molde escolhe as suas e marca "corta/não corta". Concluída em 30/09/2026. No caminho: como todo cliente usa o mesmo "Tenis", as buscas que caíam em "cortes da mesma categoria" (`Arquivo.cortes_do_molde`, `MoldMatchService`) passaram a ficar dentro do cliente — sem isso, uma arte pegava o corte e os tamanhos de outro cliente.
- **4/5 — Código do molde.** Código fixo `NNN-ABR` (número por cliente, somando todas as categorias, nunca reutilizado: a MKS com jogging vira 004-JGG), sufixo livre, `variacao_de` (a variação nasce com as partes da base copiadas; a herança de verdade é a Fase 5) e as colunas `version`, `base_id` e `published_at` (antiga Etapa 1.3). Concluída em 30/09/2026: o cliente do molde fica fixo depois de criado; um molde pode ser variação de outro de **outro cliente** (segue a numeração do seu cliente) e nasce com modelo, grade, partes e **ligações com os cortes** da base copiadas.
- **5/5 — Referência e Nome.** Referência (de um molde, select com "criar nova") e, na arte, `referencia` e `nome`, com o nome completo calculado, o pré-preenchimento e as sugestões descritos nas regras do domínio, e a trava de uma arte por corte + referência + nome. Concluída em 01/10/2026: referência e nome são preenchidos sozinhos ao escolher o molde, lidos do nome do arquivo (a referência é criada no molde se faltar); a "trava" virou um aviso — a arte repetida (mesmo nome completo) oferece "tornar nova versão" da primeira; até a Etapa 1.2 juntar os tamanhos numa arte só, o tamanho entra na comparação.

Exemplo de como os dados reais ficam na nova estrutura (serve de roteiro para os testes; não é migrado):

| Hoje | Vira |
| --- | --- |
| Molde "Tenis Baixo" | Modelo Tenis [TNS] › Produto Tênis |
| Molde "Jogging" | Modelo Jogging [JGG] › Produto Tênis |
| Modelo "19-20-25" (MKS) | Molde 001-TNS |
| Modelo "21-24" (MKS) | Molde 002-TNS, sufixo "Furado", variação do 001 |
| Modelo "28-29" (MKS) | Molde 003-TNS, sufixo "Velcro", variação do 001 |
| Modelo "NB Fuel" (GMS) | Molde 001-JGG, sufixo "NB"; artes marcadas na referência Fuel |

As referências 19 e 20 da MKS são criadas pela tela.

**Etapa 1.2 — Cortes por tamanho individual.** Três PRs em série (decidido em 30/09/2026). Concluída em 07/10/2026 (PRs #122 a #133); com ela, a Fase 1 está completa.

- **1/3 — Tipo de grade e tamanhos.** Cada tamanho de um corte declara os números que atende e tem um rótulo (o par "29-30"), definido na organização do DXF pelo tipo de grade do corte (Par, Ímpar, P/M/G ou Furada, com dedução automática; regras do domínio). Validar cobertura do intervalo do molde, sem buracos nem sobreposição por parte. Casos reais para testar a dedução (os cortes atuais são amostras, não são migrados): um só número por tamanho é o **último** do par ("24, 26…34" = Par 23-24…33-34; "35, 37…43" = Ímpar 34-35…42-43); nomes escritos ("34-35", "24-25-26") ficam como estão; o que não deduz ("Size 1") a pessoa preenche. Concluída em 01/10/2026: a cobertura do intervalo do molde **avisa sem bloquear** (o molde pode ganhar o intervalo depois, e um corte que atende vários moldes pode estar certo para uns e não para outros) — na página do corte e na parte do molde; salvar a organização atualiza os tamanhos no lugar, sem desligar as artes deles. A detecção lê os números do intervalo no nome do arquivo ("35 AO 43"); sem ele, os tamanhos vêm como "Size N" e a pessoa escolhe o tipo.
- **2/3 — Arte por parte e tamanho.** A arte passa a ter um arquivo por parte × tamanho, com o **agrupamento no upload** e a tela de conferência (regras do domínio); um card por arte na galeria, as partes e os tamanhos na página dela. DTF, estampa corrida e cor lisa reaproveitam esse agrupamento na Fase 2. Em três PRs (decidido em 02/10/2026):
  - **parte 1 — a arte como envelope dos arquivos:** tabela `artes` (cada arquivo continua sendo um `Arquivo`, com versões, processamento e prévia próprios); molde, cliente, referência e nome iguais em todos os arquivos da arte; um card por arte; a lista por parte e tamanho na página, com "acrescentar arquivo", "juntar com outra arte" e "separar"; o tamanho lido do nome do arquivo ("…-29_30", "…-P") é tentado antes das medidas na busca automática. Concluída em 04/10/2026.
  - **parte 2 — aprovação por arte** (regras do domínio). Concluída em 05/10/2026.
  - **parte 2b — piloto de cada parte** (regras do domínio): marcar o piloto na página da arte e na oferta da arte repetida; o aviso "anterior ao piloto atual". Concluída em 05/10/2026.
  - **parte 3 — agrupamento no upload**, com a tela de conferência (inclui marcar o piloto, sugerido pelo peso ou pelo formato PSD/AI/CDR). Concluída em 05/10/2026, com as decisões: a conferência só aparece quando algum grupo junta 2 ou mais arquivos ou há piloto sugerido; uma arte já cadastrada com a mesma referência e nome é **sugerida, nunca marcada** ("Uma nova arte" vem marcado); arquivo sem parte no nome fica com a parte vazia e destacada, para a pessoa escolher (ou vem depois, pelo corte); piloto sugerido = PSD, AI ou CDR, ou 3 vezes ou mais a mediana do peso dos outros arquivos da mesma parte. Nomes diferentes (o piloto "20-BLUEY AZUL" e a produção "20-cachorro marinho") são juntados à mão na conferência ("Join with…").
- **3/3 — Pedido novo.** O pedido passa a ter um tipo, **um por pedido** (decidido em 30/09/2026): calçado agora; DTF e tecido (estampa corrida e cor lisa juntas, no mesmo pedido) na Fase 2. Tipos diferentes são pedidos separados. O pedido de calçado entra por molde + referência + nome (ex: 001-TNS · 20 · Bluey Azul) e tamanho individual, montando sozinho a arte e o corte de cada parte. Um tamanho pedido cuja arte não tem o arquivo daquele tamanho é uma **pendência que bloqueia a confirmação**, como a peça sem arte de hoje (decidido em 30/09/2026). Em três PRs (decidido em 05/10/2026), com as decisões: o item entra **pela galeria e por molde → referência → nome na página do pedido**; a falta de arquivo se resolve **dentro da arte** ("Enviar arquivo" ou "Trazer de outra arte"), o pedido sempre lê da arte; a produção mostra **uma linha por tamanho do corte, com os números dentro** ("29-30: 29×4 · 30×6 = 10") e os downloads; os pedidos de antes (grade pelo nome do tamanho do corte) foram para a **lixeira, só leitura**.
  - **parte 1 — o item é a arte, com grade por número:** `pedidos.tipo` (calçado), `itens_pedido.arte_id`, grade por número, já listada com os números que **os DXF organizados do molde** atendem (sem corte organizado, a numeração completa do produto; o intervalo do molde não entra), com "+ 23" / "+ 35" para o número seguinte da grade do produto, numa tabela responsiva (número em cima e quantidade embaixo; no celular, lado a lado); entrada pela galeria e pelo seletor da página do pedido. Concluída em 05/10/2026.
  - **parte 2 — de onde sai cada número, e as pendências** (parte × número → corte → arquivo, ou piloto na amostra, ou pendência; "Enviar arquivo" / "Trazer de outra arte"). Concluída em 06/10/2026: o "Escolher arte" por peça pendente (ligar outra arte à peça) saiu, pela decisão de resolver dentro da arte.
  - **parte 3 — produção** por parte × tamanho do corte, em três PRs (decidido em 06/10/2026, layout estudado num canvas): **3a** a página do pedido em duas colunas — cada item vira uma matriz (números nas colunas; "Pares" e cada parte nas linhas, com o tamanho do DXF ✓ ou "sem arquivo"), e um painel ao lado com o resumo, o Confirmar e as pendências (uma por parte × tamanho do DXF, com "Enviar arquivo" / "Trazer de outra arte"); **3b** a página de **Corte** da fábrica (uma linha por parte × tamanho do DXF, com a prévia do DXF e o total em peças; "Baixar os DXF (.zip)" com todos os tamanhos), com "peças por par" e "espelhada" em cada parte do molde; as partes "não corta" ficam fora do Corte (decidido em 06/10/2026); **3c** a página de **Impressão** (por arte, um arquivo por linha, em peças, com as partes "não corta"; "Baixar as artes (.zip)"), com o **lado** (direito / esquerdo) em cada arquivo de parte espelhada — dois arquivos, cada lado com a sua pendência; um arquivo **sem lado** vale para os dois até chegar um com lado naquele tamanho (decidido em 07/10/2026); a conferência do upload lê o lado do nome como um pedaço próprio, "DIR" / "ESQ" (ex: "20-BLUEY-LATERAL-29_30-ESQ", decidido em 07/10/2026).

**Etapa 1.3 — Colunas de versão e base.** Absorvida pela 1.1 (4/5): o Molde já nasce com `version`, `base_id` e `published_at`. A Referência não é versionada, porque agrupa artes e não faz parte do catálogo.

## Fase 2 — Pronto para o beta

O que o chão de fábrica precisa desde o primeiro cliente, antes das saídas de produção completas da Fase 6. Decidido em 30/09/2026: além do calçado com corte, o beta já tem **etiquetas DTF, estampa corrida e cor lisa** (regras em "Trabalhos sem corte", no glossário). As etapas estão na ordem de execução (revista em 30/09/2026): as etapas de produção (2.2) vêm antes do DTF e do tecido, que as usam; o cliente final fica por último, porque filtra as consultas de todos os tipos de pedido.

**Etapa 2.1 — Download da arte.** Absorvida pela Etapa 1.2 (3/3, parte 3c, 07/10/2026): a página de Impressão do pedido baixa cada arte com o nome completo (sem acento, com o lado) e todas num zip. Era: na seção Produção do pedido, ao lado do DXF de cada tamanho (já existente), baixar a arte da peça: no mínimo o original aprovado, com o nome completo calculado da arte (`002-TNS_20_Bluey Azul_Lingua_29-30`, sem acento no arquivo). As saídas geradas (TIFF, JPG, PDF) continuam na Etapa 6.3.

**Etapa 2.2 — Ciclo do pedido e etapas de produção.** Rascunho → confirmado → em produção → entregue, com as etapas de produção de cada tipo de item: calçado (imprimir, cortar), DTF em rolo (imprimir) ou cortado (imprimir → cortar), estampa corrida e cor lisa (imprimir no papel → transferir para o tecido; a transferência espera o material quando ele falta).

  Decidido em 07/10/2026, em três PRs:
  - **Etapas por tipo de pedido em `config/etapas_producao.yml`** (a tela para configurar etapas e o que roda em paralelo fica para depois; junto dela, decidir **quem dá baixa em cada etapa** — hoje a ação "Atualizar produção" vale para todas —, por exemplo a conferente estampar os pedidos de reposição: permissão por etapa, a baixa da Conferência da reposição valendo pela Estamparia, ou a baixa da Estamparia na página da Conferência; adiado em 09/10/2026). Calçado: **Impressão** e **Corte** começam juntos; **Estamparia** trava nas duas (sem papel impresso e sem peça cortada não há o que prensar); **Conferência** trava na Estamparia. A parte "não corta" pula o Corte (Impressão → Estamparia → Conferência).
  - **Baixa granular, escolhida na hora**: Impressão, Estamparia e Conferência por parte/tamanho > referência > pedido inteiro; Corte por tamanho > pedido inteiro. Uma baixa num nível maior cobre só as linhas ainda abertas. O botão fica ao lado do download e pede a medida: **metragem** na Impressão (papel) e no Corte (tecido), **quantidade de peças** na Estamparia e na Conferência. O peso do tecido fica para depois (a gramatura é por metro linear).
  - **O esperado vem dos próprios arquivos**, sem cadastro: cada arquivo de arte e cada tamanho do DXF sabem quanto do metro linear uma peça ocupa — a arte pelo retângulo do arquivo na largura do papel (a arte do calçado não gira: a largura do arquivo vai na largura do rolo), o DXF por um encaixe simples das cópias da peça (o eixo vertical do DXF corre ao longo do rolo) na largura do tecido do material, com o giro que cada corte permite — "não pode girar", 180° ou 90°, marcado na página do corte por quem sobe o corte, sem padrão (nem sempre é o mesmo; algumas laterais TNS e BT vão com o lado comprido no comprimento do rolo); até marcar, o consumo não é calculado e o card avisa (decidido em 08/10/2026). Conferido com um encaixe real em 08/10/2026: lateral 29-30 a 1,40 m, 30 peças em 77,12 cm = 38,9/m, o cálculo com 90° dá 39,3; língua 29-30, 65/m real, 64,7 calculado. **Pendente:** uma ilustração do giro e das peças no rolo na página do corte (o `bin/encaixe-dxf.js --svg` já desenha o encaixe); o pedido soma metros por peça × peças. A largura do papel é um parâmetro do dono (a 2.3 o transforma em material).
  - **Aviso abaixo e acima do esperado**, com limites do dono (padrão −10% e +25%); o operador corrige ou confirma, e a baixa fica marcada fora da faixa.
  - **Ciclo**: confirmado → em produção sozinho na primeira baixa; "Marcar como entregue" (avisa o que falta, não trava); entregue fica só leitura; desfazer baixa até a entrega, com histórico; ação nova `atualizar_producao` na grade de Funções.
  - **1/3 — Metros por peça** (concluída em 07/10/2026): os parâmetros do dono (largura do papel e a faixa do aviso), os metros por peça da arte e do DXF (`bin/encaixe-dxf.js`, calculado em fila por largura) e a metragem esperada nas páginas de Corte (por material) e de Impressão. **2/3 — Etapas e baixas** (concluída em 08/10/2026): `config/etapas_producao.yml`, a baixa por linha, referência ou pedido nas páginas de Impressão e Corte e nas novas de Estamparia e Conferência, com o aviso fora da faixa, as travas e a ação "Atualizar produção" na grade de Funções (dada às funções Admin e Produção). **3/3 — Ciclo do pedido** (concluída em 08/10/2026): o pedido vira "em produção" sozinho na primeira baixa e "entregue" pelo "Marcar como entregue", que avisa as etapas em aberto e deixa entregar assim mesmo; entregue fica só leitura. A baixa é desfeita até a entrega (riscada no histórico da etapa, com quem desfez), recusada enquanto uma etapa que dependia dela já usou aquelas linhas; desfeita a última, o pedido volta a "confirmado". O painel e a lista de pedidos mostram o andamento de cada etapa, e a lista filtra por status.
  - **4/4 — Reposição** (decidida em 08/10/2026, revista e concluída em 09/10/2026: a conferência que vem com falta — por linha ou por grupo — abre a contagem linha a linha, cada linha com **☑ Impressão ☑ Corte** marcados, e a conferente desmarca o que não precisa refazer; as peças **acumulam numa reposição em aberto** do pedido, que vai para a produção **sozinha quando a Conferência termina** ou antes pelo botão **"Gerar reposição"**; uma falta depois disso abre outra): na Conferência, uma baixa com menos peças que o esperado **sempre** gera um subpedido de reposição ("Reposição de #…", do mesmo cliente), que já nasce confirmado, conta em **peças** (só as que faltaram, de cada linha, ex.: "Lateral 29-30 ESQ: 1 peça") e passa pelo **processo inteiro** de novo (Impressão → Corte → Estamparia → Conferência). A linha do original fecha com o que foi conferido e aponta para a reposição; os dois pedidos mostram a ligação; uma reposição pode gerar outra. Na entrega, o original **avisa e deixa escolher** se há reposição em produção (entregar parcial ou esperar).

**Etapa 2.3 — Estoque e materiais.** Estoque da empresa (hoje só existe estoque por cliente); o papel de transferência como material, com a sua largura; preço por metro no cadastro de materiais. Baixa automática na confirmação do pedido (tecido do cliente ou da empresa, e o papel); sem saldo, avisa e marca "aguardando material", sem bloquear, porque a impressão no papel pode ser adiantada.

  Decidido em 09/10/2026 (revisto: o estoque fica **lançado à mão** por enquanto):
  - **Estoque em metros lineares.** Cada material é **tecido, papel ou filme** (o filme de dublagem), com **preço de venda por metro** no cadastro; o "valor" das entradas é o custo. Existe o **estoque da empresa** (movimento sem cliente, marcado "Dono: Empresa") além do material de cada cliente, e a página de Materiais mostra o saldo de cada dono.
  - **Papel padrão** nos Parâmetros (um material do tipo papel): a largura dele encaixa as artes; sem papel cadastrado, vale a largura digitada.
  - Concluída em 09/10/2026 nesse escopo. **Para depois, juntos:** a baixa automática do esperado na confirmação (tecido pelo Corte, papel pela Impressão; o tecido do pedido sai **do cliente ou da empresa, escolhido uma vez para o pedido inteiro**; o papel é sempre da empresa e o pedido pode trocar o padrão), o **ajuste pelo real** das baixas de Impressão e Corte, o **"aguardando material"** sem saldo (baixa assim mesmo, saldo negativo, sai sozinho com a entrada) e as telas de **venda de tecido** e de **dublagem**.
  - **Dublagem (para depois, decidido em 09/10/2026; revisto em 27/10/2026 na Etapa 2.9 — o serviço deixa de ir embutido no filme):** o dublado é um **material composto** (dois tecidos + o filme, **1 m de cada por metro**; a perda informada em cada dublagem fica para o futuro), com preço sugerido = tecidos + filme e preço final decidido no cadastro. A falta de dublado de pedidos confirmados **acumula numa dublagem em aberto por combinação e por dono**; o botão **"Gerar pedido de dublagem"** passa para o operador; feita, dá saída nos componentes e entrada no dublado. O serviço para o cliente (ele traz os tecidos) entra na dublagem do dono dele, e o dublado volta ao estoque dele e é entregue; cobra-se só o **filme** (o serviço vai embutido no preço do filme). Uma **lista de dublagens** (em aberto, geradas, feitas).
  - **Saída na confirmação e ajuste pelo real (decidido em 19/10/2026), em três PRs:** **2.3d1** de onde sai cada material (concluída em 19/10/2026), **2.3d2** a saída do esperado na confirmação com o "aguardando material" (concluída em 20/10/2026; sem lançar saídas dos pedidos confirmados antes), **2.3e** o ajuste pelo real nas baixas (concluída em 20/10/2026); venda de tecido e dublagem ficam como etapas próprias.
    - **Venda em várias etapas (decidido em 20/10/2026, adiada):** vender tecido não é uma tela — começa pelo tecido (com ou sem arte, com ou sem dublagem) ou pela estampa, em várias etapas; fica para uma análise própria, junto com a dublagem. No lugar, o pedido de tecido de hoje ganhou o layout das telas de pedido de cor lisa (canvas "Cartões de calibração"): a lista `/pedidos/tecido` com cartões por status e busca, e o **"Repetir pedido"** (rascunho novo com os metros desta vez e os preços cobrados, avisando o preço abaixo do valor de hoje). Pagamento, NF, impressora e rodadas da cor ficam de fora.
    - **Dono do tecido em cascata cliente → molde → pedido** (em branco herda; sem nada, "cliente"); no tecido, cliente → pedido. Escolhido pela equipe na página do cliente, do molde e no painel do pedido (calçado, DTF e tecido). Num calçado com moldes diferentes, cada item segue o seu molde, a menos que o pedido marque.
    - **Papel e filme do pedido:** o pedido troca o papel padrão (qualquer largura; a metragem esperada acompanha). O filme do DTF vira material, tipo novo **"filme DTF"** (separado do filme da dublagem), com **"Filme DTF padrão"** nos Parâmetros, cuja largura substitui a digitada; o pedido DTF troca o filme só entre filmes da largura do padrão (o encaixe gravado continua valendo).
    - **O que sai na confirmação:** calçado, o tecido das linhas de Corte (dono da cascata) e o papel da Impressão (da empresa); tecido, o tecido e o papel nos metros do item; DTF, o filme nos metros do encaixe. Uma linha sem material ou metragem não sai e é avisada. A reposição liberada sai também; o pedido na lixeira deixa de contar.
    - **Ajuste pelo real (2.3e, decidido em 20/10/2026):** cada baixa em metros lança só a diferença (real − esperado das linhas que cobriu) — saída se gastou mais, entrada se gastou menos — ligada à baixa; desfeita, para de contar. Só ajusta o material × dono que teve saída na confirmação. Uma baixa de linhas de vários materiais pede uma medida por material; os donos de um mesmo material dividem a diferença pelo esperado. Aparece no histórico de movimentos (com a etapa), no histórico de baixas e no painel do pedido (saída, ajustes, real até agora).
    - **Falta lançada na baixa (decidido em 05/11/2026):** quem dá a baixa sabe que o material chegou. Se a etapa consome material e as linhas deixam o pedido aguardando um material delas, abre-se um modal. Ele pede a entrada (no mínimo o que libera o pedido; mais, se veio mais) e não há baixa sem ela. Quem tem Estoque: editar lança direto; quem não tem precisa do e-mail e da senha de quem tem. A entrada guarda a baixa, quem lançou e quem autorizou, e continua valendo se a baixa for desfeita. A **entrega** faz o mesmo para todo material que o pedido ainda espera: no primeiro teste, o #d4f30331 foi entregue sem a Calandra, e o estoque ficou devendo sem pedir nenhuma entrada.
    - **"Aguardando material" por ordem de confirmação, calculado na hora:** as entradas cobrem primeiro as saídas mais antigas; o pedido cuja saída passa do que entrou fica aguardando, com o material e os metros que faltam (lista com filtro, painel, Materiais); sai sozinho com a entrada; nunca bloqueia. O cliente final vê o selo, e os metros só do tecido dele.

**Etapa 2.4 — Parâmetros e preços do dono.** Largura do filme DTF (60 cm), margem das bordas (1,5 cm), espaçamento padrão, fileiras extras (padrão do dono, alterável no pedido), preço geral por metro do DTF (ex: R$ 120), preço da impressão por metro linear, **o mesmo para estampa corrida e cor lisa** (igual para qualquer largura), custo único do corte por unidade, metragem mínima dos pedidos de tecido e o padrão de "cobrar excedente". Preços acordados por cliente (por metro e/ou por unidade de cada tamanho) valem antes dos gerais. "Cobrar excedente" segue a cascata dono → cliente → pedido. Nova ação na grade de Funções: "aprovar pedido abaixo do mínimo".

  Decidido em 09/10/2026 (feito primeiro para o calçado; o resto entra com a 2.6 e a 2.7):
  - **Calçado é cobrado por par.** O preço fica **no molde**, em faixas de números da grade do produto (ex: 23–30 R$ 9,00; 31–43 R$ 11,00), que não se sobrepõem e podem passar do trecho do molde. Como o molde é de um cliente só, o preço dele já é o preço acordado com o cliente.
  - **Gravado ao confirmar:** cada número da grade do pedido guarda o preço da hora; mudar o molde depois só alcança rascunhos.
  - **Sem preço, não confirma:** um número sem preço (ou a arte sem molde) é uma pendência como as outras, com o link para o molde.
  - **Custo por par**, sempre estimado na hora: os metros de impressão de cada arquivo da arte naquele tamanho × peças por par × **custo da impressão por metro** (papel, tinta e máquina, um valor só), mais as peças cortadas × **custo do corte por peça** — os dois nos Parâmetros. Os metros são o caminho para o custo por par, base da futura **calculadora de preço**. O tecido fica fora até a origem do tecido por pedido (Etapa 2.3, adiada).
  - **Para a calculadora de preços (analisado em 09/10/2026): o custo do corte automatizado**, no lugar do custo por peça digitado. O dono informa o **valor da hora do corte** (Parâmetros); cada material tem a sua **velocidade de corte** (mm/s) e a quantidade de **dobras** (camadas cortadas juntas). Tempo de uma peça = linha de corte do tamanho (contorno + linhas internas, já medida do DXF em `tamanhos.total_line_mm`) ÷ velocidade × **fator de folga** ÷ dobras; custo = tempo × valor da hora. A folga cobre o deslocamento entre as peças, as curvas e a aceleração, e é calibrada por medições reais. No pedido vale o material do item; na página da arte (sem material), um material padrão ou o custo por material.
    - Medição de referência (corte `6bd0cd9a`, Cabedal 29-30 do 001-JGG INF, 1.058 mm de linha por peça): 14 pares por metro (28 peças, 29,6 m de linha); a 100 mm/s seriam 4:56 de faca, o real foi **6:43** (folga ≈ 1,36). Arredondado para 7:00 por metro → 120 pares/hora; com 4 dobras, **476 pares/hora**. Juntar mais 2 ou 3 medições (outros moldes e materiais) antes de fixar a folga.
  - Preço, custo e margem por par aparecem no pedido (bloco "Valores") e na página da arte, só para quem tem a nova ação **"ver valores"** na grade de Funções (o Admin recebe; editar as faixas também pede catálogo: editar). Reposição não tem valor: é interna.

**Etapa 2.5 — Numeração automática e "entra no catálogo".** Sequências por empresa que nunca reutilizam números: `DTF-863`, `CR-4114`, e a variação por família de cor (`Amarelo v42`, família reconhecida pelo tom do arquivo). Cada empresa começa do 1, sem migrar os números atuais (o primeiro cliente sobe os arquivos em ordem; o número antigo fica no nome original do upload, pesquisável). Os tamanhos de uma etiqueta chegam juntos pelo agrupamento no upload. Marcação "entra no catálogo" para etiquetas DTF e estampas corridas (desmarcada por padrão) e cores lisas (marcada por padrão).

  Decidido em 12/10/2026, em dois PRs (2.5a tipo, numeração e coleção geral; 2.5b a cor lisa medida em Lab — ver "Trabalhos sem corte"): o tipo do trabalho fica **na arte** (`artes.tipo`: calçado, etiqueta DTF, estampa corrida, cor lisa), com o número e a marcação "entra no catálogo"; os arquivos continuam artes. A pessoa **escolhe o tipo no envio** (um seletor para o envio todo, trocado por grupo na conferência e na página da arte enquanto nenhum pedido a usa); o número nasce quando a arte ganha o tipo e nunca volta (trocar de tipo dá outro). A **coleção geral** é vista por **todo cliente final** (sem chave por cliente), só para ler: ele não vê de quem é, não mexe e não aprova — só o cliente dono aprova. Até a 2.6/2.7, só artes de calçado entram em pedido.

  Decidido para o 2.5b (12/10/2026): o **sistema dá o nome** da cor lisa e a fábrica passa a usá-lo — a família pela tabela fixa (em LCh: Preto, Branco, Cinza, Bordô, Marrom, Bege, Rosa, Vermelho, Laranja, Amarelo, Verde, Azul, Roxo; um vermelho claro é Rosa), **sem troca manual**, e o número por família, **sem o "v"**: `Laranja 1`. Cada cor iniciada é única; um ajuste de tom é uma **versão nova**, como nos arquivos — medida de novo, com o mesmo nome. Aviso de **cor parecida** na página e no card: "praticamente igual" (ΔE2000 ≤ 1) e "parecida" (≤ 3), sem travar. **Material** opcional, fora do nome; a comparação olha todos os materiais. Tela **"Cores"**: a cartela e a tabela.

  Decidido para o 2.5c (12/10/2026): as obras sem corte **não têm peça, lado nem piloto**: cada arquivo já é o editável. Na produção, o sistema compacta o arquivo da estampa corrida e da cor lisa, e o DTF tem o tratamento dele (2.6). A estampa corrida e a cor lisa também **não têm tamanho**, porque são vendidas por metro; o DTF guarda o tamanho dele (P/M/G ou numérico). Nenhuma delas mostra o **consumo de papel por peça** nem o **custo por par**: a corrida e a cor lisa têm preço fixo por metro, e o encaixe do DTF no filme vem na 2.6. No envio de DTF, o **número do começo não separa** os tamanhos (decidido em 13/10/2026: "872/873/874-ENCRUZILHADA DO SUL" P, M e G viram uma etiqueta; o número antigo fica no nome original), e trocar o tipo do envio refaz o agrupamento. O sistema limpa esses campos ao salvar o arquivo e ao trocar o tipo da arte; a página da arte, o card e a conferência do upload deixam de mostrá-los. **Páginas de pedido:** o pedido de DTF é por etiqueta × tamanho, e o de tecido (corrida e cor lisa) é em metros; nenhum dos dois tem a matriz de peças do calçado, consumo calculado ou custo por par.

**Etapa 2.6 — DTF.** Etiqueta com grade P/M/G ou numérica; a medida de cada tamanho é lida do arquivo; espaçamento sugerido opcional por arte. Pedido por etiqueta e tamanho, entrega em rolo ou cortada (por pedido). Encaixe estimado na largura útil do filme, testando a rotação de 90° de cada etiqueta; a quantidade real completa as fileiras e soma as fileiras extras (sem metragem mínima: o mínimo é uma fileira cheia), e o excedente vai sempre para o cliente. Cobrança alternada no pedido entre metro (sempre a metragem total) e quantidade (preço por unidade calculado do preço por metro, arredondado para cima; o excedente é cobrado ou não conforme a cascata); o corte é cobrado sobre tudo o que foi cortado. O preço editado no pedido nunca apaga o sugerido, para medir o desconto por pedido, por cliente e no total. O RIP monta a folha.

  Decidido em 13/10/2026, em três PRs: **2.6a** a etiqueta e os parâmetros; **2.6b** o pedido de DTF (etiqueta × tamanho, rolo ou cortada, o encaixe com a rotação de 90°, as fileiras extras e o excedente em metragem, as etapas Impressão e Corte, o download para o RIP); **2.6c** a cobrança (metro ou quantidade, a cascata do excedente dono → cliente → pedido, o preço editado que guarda o sugerido). Na 2.6a:
  - os tamanhos de uma etiqueta seguem a **medida do arquivo** (área, do menor para o maior; o rótulo desempata; sem DPI vai para o fim), na página e no card;
  - cada tamanho mostra sua medida em cm, lida do arquivo em uso e nunca gravada;
  - o **filme DTF é só uma largura** nos Parâmetros, sem material: 600 mm, com margem de 15 mm em cada borda (570 mm úteis);
  - o **espaçamento** padrão é de 1,5 mm nos dois sentidos. A etiqueta pode ter o seu, em mm, que só a equipe vê e altera na página dela; o cliente final não vê;
  - as **fileiras extras** por pedido são um parâmetro (padrão 0), que o pedido poderá mudar na 2.6b.

  A 2.6b ficou em dois PRs (decidido em 13/10/2026): **2.6b1** o pedido de DTF e **2.6b2** a produção (etapas Impressão e Corte, baixas e o download para o RIP). Na 2.6b1:
  - o **tipo do pedido vem do item**: a etiqueta vai para o rascunho DTF do cliente e o calçado para o de calçado; um rascunho vazio assume o tipo do primeiro item, e um pedido nunca mistura tipos;
  - **cada tamanho de cada etiqueta tem as suas fileiras** (D2): a quantidade real completa a última fileira, e o excedente vai para o cliente. Cada linha vai **em pé**, ou girada a 90° quando a equipe marca a etiqueta (decidido em 16/10/2026: escolher a posição que dava menos metros girava etiquetas demais). A marca "Girar 90° no filme" é uma só para a etiqueta inteira, na página da arte, e o preço calculado segue a posição marcada; um tamanho que só cabe no outro sentido vira pendência ("marque Girar" / "desmarque o giro"), e o pedido confirmado mantém o encaixe gravado;
  - as **fileiras extras** são por linha (D3): o pedido tem um padrão, que nasce do parâmetro do dono, e cada linha pode ter o seu (em branco segue o pedido);
  - o **cliente é do pedido, não da etiqueta** (D4): a equipe escolhe o cliente no pedido DTF; o cliente final pede etiquetas da coleção geral para o próprio rascunho; uma etiqueta fora do catálogo tem de ser do cliente do pedido; a confirmação não divide o pedido por cliente;
  - o **cliente final** vê a quantidade real, o excedente e a metragem, e altera as fileiras extras do próprio rascunho (D5: ele controla o que precisa a mais); a rotação e o espaçamento são da equipe;
  - o **encaixe de cada tamanho fica gravado no arquivo** (quantas por fileira e o passo da fileira, em pé e girada), refeito quando a medida, o espaçamento ou o filme mudam, e aparece na página da etiqueta; o pedido só conta as fileiras. Ao **confirmar**, o encaixe de cada linha é gravado no pedido, para que uma versão nova ou um filme novo não mudem um pedido já confirmado;
  - **rolo ou cortada** fica no pedido (padrão rolo).

  A **2.6c** (preços) veio antes da 2.6b2 (decidido em 13/10/2026): o preço é gravado na confirmação, então um pedido confirmado sem preço teria de ser consertado depois. Na 2.6c (decidido em 13 e 14/10/2026):
  - **preços do dono** nos Parâmetros: o metro do DTF, o corte por unidade, a cobrança padrão (por quantidade) e "cobrar excedente" (sim); **preços combinados com o cliente** na página dele, em branco seguindo o dono;
  - **o preço por unidade fica na etiqueta** (D1), por tamanho: o **calculado** (preço por metro ÷ unidades por metro, arredondado para cima no centavo), gravado quando a etiqueta é encaixada e refeito quando o encaixe ou o preço por metro mudam, e o **combinado**, que a equipe digita por cima (D6) e que para de seguir o recálculo; servem para ordenar por preço no futuro. Numa etiqueta do catálogo, vale para todos (D4);
  - no pedido, o preço por unidade de cada linha segue a cascata: o editado no pedido, o combinado da etiqueta, o calculado com o preço por metro do cliente que pede e o calculado da etiqueta;
  - **a cobrança** (por metro ou por quantidade) e o "cobrar excedente" seguem a cascata dono → cliente → pedido (D2); por metro, sempre a metragem total;
  - **o corte**, na entrega cortada, é uma linha à parte: as impressas × o preço por unidade cortada, do cliente ou do dono (D5). O custo do corte fica para uma regra futura;
  - **o preço editado** (D3) é o mesmo que a cobrança usa, com o de partida ao lado e o desconto medido; na confirmação, os dois são gravados;
  - sem preço, o pedido não confirma; o cliente final, com os "valores" abertos, vê só o que paga, sem o de partida nem o desconto.
  - **o nome da etiqueta** (e da estampa corrida) é lido do nome do arquivo, como no calçado (decidido em 14/10/2026: o pedido mostrava só "DTF-4"): "872-ENCRUZILHADA DO SUL- P - 1,6 X 1,7" vira "DTF-4 · ENCRUZILHADA DO SUL". A cor lisa continua com o nome do sistema.
  - **uma tabela por etiqueta** (decidido em 14/10/2026: o preço de cada linha aparecia duas vezes): a partida, o preço por unidade e o subtotal ficam na tabela do encaixe da etiqueta, com o rodapé somando a etiqueta; embaixo, "Valores do pedido" só com o que é do pedido inteiro (as etiquetas somadas, o filme por metro, o corte, o total e o desconto), e o total também no resumo. No celular cada tamanho vira um bloco.

  A **2.6b2** (produção, decidida em 15/10/2026):
  - **cada linha é uma etiqueta × tamanho** (D1), a mesma da tabela do pedido; a baixa pode ser da linha, da etiqueta ou do pedido;
  - a **Impressão** dá baixa em **metros de filme** (D2), conferidos contra o encaixe gravado na confirmação, com a faixa de tolerância do dono;
  - o **Corte** só existe na entrega **cortada** (D3): baixa em unidades cortadas (as impressas, com o excedente), depois da impressão da linha. Em rolo, só a Impressão. Sem conferência nem reposição no DTF por enquanto;
  - **o arquivo para o RIP** (D4): um link por linha, com a quantidade no nome ("DTF-4_ENCRUZILHADA DO SUL_P_128un_girada.tif"), e o zip de todos. O tamanho da etiqueta marcada para girar vai **girado 90° pelo sistema**, numa cópia feita em segundo plano na confirmação. O TIFF gira com o `tiffcrop` (D4.1), porque o ImageMagick perdia um dos canais spot (o branco); os nomes dos spots são copiados de volta. Um formato que o sistema não gira vai como está, marcado "girar no RIP". Os arquivos só saem depois da confirmação.

**Etapa 2.7 — Estampa corrida e cor lisa.** Estampa corrida: só o módulo é guardado (o RIP monta a repetição); pedido em metros lineares, na largura do tecido (editável no pedido), sobre um material da empresa ou do cliente; preço da impressão por metro linear, mais o tecido (preço do cadastro) quando o material é da empresa; metragem mínima, com aprovação de quem tem a ação na grade abaixo dela. Cor lisa: cada versão é uma cor própria (família reconhecida pelo tom + variação, material, cliente opcional, arquivo de referência 5 × 5 cm) e todas continuam valendo; é pedida como tecido liso, com as mesmas regras da estampa corrida. Só a cor final é cadastrada (as tentativas do desenvolvimento ficam fora).

  Decidida em 16/10/2026, em três PRs: **2.7a** o pedido de tecido; **2.7b** os preços (impressão por metro, o tecido da empresa, combinados com o cliente, editados no pedido com o de partida) e a metragem mínima com a aprovação; **2.7c** a produção (etapas, baixas e o arquivo para o RIP). Na 2.7a:
  - **cada item é uma arte num material**, com os seus metros (uma casa decimal: "12,5 m") e a sua largura, que nasce da largura do material e pode ser editada; a mesma arte em dois tecidos são dois itens. Sem grade nem peças;
  - **o dono do tecido** (do cliente ou da empresa) é um só para o pedido inteiro, como decidido na 2.3; a lista de tecidos de cada item mostra o saldo desse dono, só como informação;
  - **o cliente é do pedido**, como no DTF (D4): as cores lisas e corridas do catálogo entram em qualquer pedido, uma arte fora do catálogo tem de ser do cliente do pedido, e a confirmação nunca divide;
  - o **cliente final** altera no próprio rascunho o tecido, os metros e o dono do tecido; a largura (até onde o RIP repete o módulo) e o cliente são da equipe;
  - o item nasce com o **material da cor lisa**, quando ela tem um. Pendências: pedido sem cliente, arte de outro cliente, item sem tecido, com 0 m ou sem largura. **Mais larga que o papel** é só um aviso, porque pode haver papel mais largo.

  A **2.7b** (preços e metragem mínima, decidida em 17/10/2026):
  - **a metragem mínima vale por item** (arte × tecido), não pelo pedido inteiro (Q1);
  - **abaixo do mínimo, o item é uma pendência** até alguém com a ação "aprovar pedido abaixo do mínimo" aprovar; é cobrado pelos metros reais, e a aprovação cai se os metros mudarem — quem aprovou e quando ficam gravados (Q2);
  - **o preço da impressão por metro** é do dono (Parâmetros), com um **preço combinado por cliente**; a **metragem mínima é só do dono** — um cliente especial passa pela aprovação (Q3);
  - **cada item tem dois preços editáveis** pela equipe: a impressão por metro e, quando o tecido é da empresa, o tecido por metro (o do cadastro do material), cada um com o de partida ao lado; a confirmação grava os dois (Q4). Sem preço, não confirma;
  - **o cliente final**, com "valores" aberto, vê o preço por metro que paga e o subtotal, nunca o de partida nem o desconto; vê a pendência do mínimo como **dele**, com o valor do mínimo, e pode aumentar os metros (Q5).

  A **2.7c** (produção, decidida em 19/10/2026):
  - **duas etapas** (Q1): **Impressão** (o papel) e **Calandra** (a transferência para o tecido), as duas em metros, com o esperado nos metros do item e a faixa de tolerância do dono; a Calandra de cada linha só depois da Impressão dela. Cada linha é um item (arte × tecido); a baixa é da linha ou do pedido. Sem conferência nem reposição por enquanto;
  - **o arquivo para o RIP** (Q2) leva os metros e a largura no nome ("CR-12_FLORAL_12,5m_1400mm.tif"), um link por item e o zip de todos, só depois da confirmação. É uma **cópia compactada feita no envio do arquivo**, para o pedido já encontrá-la pronta: o TIFF com LZW (`tiffcp`), com os nomes dos spots copiados de volta; outro formato, uma falha ou uma cópia que não fica menor mandam o original.

**Etapa 2.8 — Cliente final.** Decidida na Etapa 0.5 como etapa própria antes do beta (incluída em 29/09/2026). Vínculo do tipo cliente ligado a um Cliente, vendo só os próprios pedidos, moldes e artes (toda consulta filtrada pelo cliente); envia material e aprova artes no sistema ("aprovada pelo cliente no sistema").

  Decidido em 10/10/2026, numa série de 5 PRs:
  - **As mesmas telas para todos** (como numa rede social: todo mundo vê a mesma tela, mas não vê tudo de todos). Uma **política de visibilidade** própria (`Visibilidade`) diz, para cada tipo de registro, quais a pessoa vê: a equipe vê tudo da empresa; o cliente final, só o que é do Cliente dele. Toda busca passa por ela, uma **trava** quebra os testes quando uma ação esquece, e um **teste de vazamento** percorre todas as rotas logado como um cliente procurando os dados de outro. A separação **entre empresas** continua sendo a instância de cada uma (Fase 3): a política só separa os clientes de uma mesma empresa. Um cliente que quiser usar o Neajud para os próprios clientes cria a sua empresa (outra instância); a mesma pessoa em duas empresas se une pela conta na nuvem (Etapa 7.1), e o que for levado de uma para a outra vai pelo compartilhamento (Fase 9).
  - **Três camadas:** a função "Cliente final" na grade de Funções (o que ele **faz**); a **visibilidade padrão** da empresa, numa tela de grade (o que fica **aberto ou fechado** por tipo, e se os itens criados depois entram abertos); e a **exceção por cliente**, numa aba da página do cliente. No formato do compartilhamento da Fase 9 (ponto de partida = o cliente, tipos, itens futuros, exceções), que começa sem as exceções por item: a árvore com caixas de seleção vem com a Fase 9, sobre o mesmo objeto. Padrões: pedidos e andamento, prévias das artes, moldes e referências, estoque dele — abertos; arquivo original da arte, cortes (DXF), valores (preço por par) — fechados; custos e margem — nunca.
  - **Acesso** criado na página do cliente ("Acesso ao sistema": pessoas com senha provisória, várias por cliente); convite por e-mail com a nuvem (7.1).
  - **O cliente monta o rascunho** (as artes dele, grade por número) e usa "Enviar para a fábrica"; a equipe confirma ou **devolve com recado**. Ele vê só as pendências que pode resolver (o arquivo que falta, com "Enviar arquivo"); as da fábrica aparecem como "em análise". Vê o preço conforme o tipo "Valores".
  - **Avisos dentro do sistema** (contador e filtro "aguardando a fábrica", o pedido devolvido no topo do cliente), sem e-mail.
  - Decidido para o 2/5: a função tem um **tipo** ("para clientes", fixo depois de criada); a empresa recebe a "Cliente final" pronta (tudo "ver", sem lixeira) e pode criar outras. Função para clientes nunca recebe lixeira, baixar/atualizar produção, gerenciar usuários nem ver valores. O acesso do cliente é criado por quem tem **gerenciar usuários**; a página Usuários lista só a equipe. Cliente na lixeira fecha o acesso das pessoas dele. O cliente final **entra em Pedidos**.
  - Decidido para o 3/5 (10/10/2026), dividido em **3a** (tipos, as duas telas e a aplicação) e **3b** (canais ao vivo por cliente): sem "itens futuros" até a Fase 9 — o tipo aberto vale para tudo dele, existente e futuro. A grade padrão (página Visibilidade) é **só do dono**, como Funções; as exceções de um cliente, na página dele, com quem tem **gerenciar usuários**. **Prévias e versões das artes deixam de ser um tipo:** sempre visíveis, porque o cliente aprova (vê todas as versões de cada arquivo; escolher a versão fica para o 4/5; "Usar esta versão" continua da equipe). Seis tipos: pedidos, moldes, estoque (abertos); arquivo original (download), cortes (DXF), valores (fechados). Fechado = os registros somem (lista vazia, link 404, menu sem o item) — com os cortes fechados some a página Corte do pedido e a comparação com o corte na arte; o original fechado tira o download; valores aberto mostra só o preço por par, nunca custo nem margem.
  - Decidido para o 3b (11/10/2026): o canal ao vivo confere **quem** assina, não só a assinatura do nome (um canal nosso, `AoVivoChannel`: os cartões da equipe só para a equipe, os de um cliente só para a gente dele, a página de um arquivo ou pedido só enquanto a visibilidade a mostra); cada cartão vai para a equipe e para cada cliente que vê o arquivo. Os nomes dos canais passam a usar o uuid (o nome padrão do Turbo levava o id inteiro na página), e o id dos cartões na página também.
  - Decidido para o 4/5 (12/10/2026), dividido em **4a** (aprovar) e **4b** (enviar arquivos): o cliente **escolhe a versão de cada arquivo** e aprova ("Aprovada pelo cliente no sistema"); se não for a versão em uso, a arte fica "aprovada em outra versão" e a equipe aplica com "Usar esta versão" — aí fica aprovada. Ele também pode **pedir alteração** com recado obrigatório: a arte fica "alteração pedida" até a equipe enviar de novo. Quem aprova é a grade: a ação "aprovar arte" numa função para clientes é aprovar no sistema (a "Cliente final" padrão vem com ela); enviar para aprovação e registrar aprovação continuam da equipe. No 4b ele envia artes novas e arquivos novos nas artes dele (sem versões nem DXF), com "Artes: editar", e toda escrita fica presa ao cliente dele. Decidido no 4b: a grade de um cliente vai no máximo a **Artes: editar** (sem excluir — a lixeira é da equipe) e **"ver"** no resto (Pedidos abre no 5/5, com o rascunho); assim ele não cadastra clientes, moldes, peças nem estoque.
  - Decidido para o 5/5 (12/10/2026): "enviado para a fábrica" é um **status** novo do pedido (`enviado`, "aguardando a fábrica"), entre rascunho e confirmado, e cada passo (enviado, retirado, devolvido com recado) fica no histórico do pedido. **Nenhuma pendência impede o envio**: as dele aparecem com o que as resolve; as da fábrica (sem corte, sem preço, na lixeira, sem cliente), como "em análise". Enviado, só a equipe edita; o cliente pode **"Retirar o envio"** enquanto não for confirmado. A equipe confirma **qualquer rascunho**, como antes (inclusive os que ela monta para o cliente por telefone). A grade do cliente vai até **Pedidos: editar** (a "Cliente final" padrão recebe); confirmar e devolver são da equipe. Avisos: o contador "aguardando a fábrica" no menu da equipe e os devolvidos, com o recado, no topo dos Pedidos do cliente. Concluída a Etapa 2.8.
  - PRs: 1/5 a política, a trava e o teste de vazamento (nada muda para a equipe); 2/5 o vínculo cliente e a função; 3a a visibilidade configurável, downloads e prévias; 3b os canais ao vivo por cliente; 4/5 aprovar e enviar arquivos; 5/5 o rascunho do cliente.

**Etapa 2.9 — Dublagem e venda em etapas.** Analisada em 27/10/2026 (com as telas no canvas "Telas da dublagem"). O cliente escolhe **a estampa, a superfície e a construção**; como é dublado (o ligante) é da fábrica e ele não vê. Sem o "CMF" e sem a nomenclatura antiga do catálogo (Inspire/Sinta/Construa): no dia a dia, estampa, superfície e base.

  Decisões:
  - **D1 — o pedido (mistura):** o cliente vê **um pedido de tecido**, cujo item é uma arte opcional sobre uma superfície ou uma construção; a fábrica vê **ordens de dublagem** ligadas ao pedido, que juntam a falta da mesma construção e do mesmo dono de vários pedidos (a "dublagem em aberto" e o "Gerar pedido de dublagem" de 09/10). O pedido mostra "aguardando dublagem", como o subpedido de reposição.
  - **D2 — as regras:** uma **rede de dublagens** num arquivo de configuração, como `config/etapas_producao.yml`, com um painel depois do uso real. A regra é **por par de grupos**: Oxford–Oxford, Oxford–Microfibra, Oxford–Cetim (e Cetim do avesso) com filme 25 ou 35 µm; Oxford–Lona com 35 µm ou mais; Oxford–EVA com 25 µm; espuma na cola, com exceções de filme. Uma **situação** ("vai frequência", "tecido molha") troca ou restringe o ligante; há materiais que só dublam com um outro. Os donos: o cliente traz os dois, um é dele e o outro nosso, ou os dois são nossos.
  - **D3 — o nó da rede é o grupo** (Oxford, Lona, EVA, Espuma…); a densidade é atributo do material (opcional no Oxford, **obrigatória na Espuma**), então a Espuma é um grupo só, com densidade e espessura em cada material.
  - **Papéis em vez de categorias:** **superfície** (vai na face) e **base** (dubla outra), um material pode ser os dois (TNT é os dois; Telinha só superfície; Espuma só base); **estampável** sim, com ressalvas (um texto que aparece como aviso) ou não. Nada se chama "tecido" nessa classificação. Os **ligantes** (filme em micras 25/35…, filme PU 100/200/300/400 — também em micras —, filme TPU, cola) são um tipo à parte, que só a fábrica vê.
  - **D5 — o grupo age como família** (o padrão de famílias com atributos obrigatórios dos PIMs, como o Akeneo): diz os papéis, se é estampável (com o texto da ressalva) e quais atributos os materiais pedem e quais são obrigatórios, de uma **lista fixa** (largura sempre; gramatura, densidade, espessura em mm, micras, fornecedor).
  - **D6 — o dublado é uma construção salva:** a superfície com o lado (trama ou avesso), as bases em ordem, a situação e os ligantes. Feita, os componentes saem do estoque e o dublado entra como material, do dono certo.
  - **D7 — o preço sugerido** é a soma das camadas **da empresa** (as do cliente ficam fora), mais os ligantes (um preço por metro de cada ligação), mais **um valor de serviço por ligação** (parâmetro do dono); o preço final se decide na construção. Revê o de 09/10, que embutia o serviço no preço do filme.
  - **D8 — antes ou depois da estampa:** a rede diz, por ligação, se dubla **antes** (o dublado pode ir para o estoque e juntar pedidos) ou **depois** da impressão (o dublado é do pedido, e a ordem espera a Calandra).
  - **D9 — em série de PRs:** **1/5** materiais como famílias (concluída em 27/10/2026, abaixo); **2/5** a rede (`config/dublagens.yml`, validado ao carregar, com uma página só de leitura); **3/5** a construção e o preço; **4/5** o item do pedido com estampa, superfície e construção; **5/5** as ordens de dublagem (saída dos componentes, entrada do dublado, baixa, "aguardando dublagem") — dividida em 5a e 5b em 03/11/2026, abaixo. O painel para editar a rede vem depois do uso real.

  A **1/5** (materiais como famílias, 27/10/2026): o grupo ganhou os papéis, o estampável com a ressalva e os atributos pedidos (página **Grupos**, a partir de Materiais); o lançamento de estoque mostra os campos que o grupo pede e recusa um material novo sem um obrigatório, dizendo qual e em que grupo; o nome do material junta densidade, espessura e micras quando existem ("Espuma TC4 3 mm"). Os grupos que já existiam ficaram superfície, estampáveis e com a gramatura obrigatória, como antes. Um obrigatório novo **não recusa** os materiais que já existem: eles ganham o aviso "falta …" na página de Materiais. O pedido de tecido só oferece o que estampa (o item que já tinha um material de grupo que deixou de estampar continua com ele) e mostra a ressalva como aviso, sem bloquear. O tipo "Filme (dublagem)" passou a se chamar "Ligante (dublagem)"; a **cola** fica de fora até a 5/5, quando os ligantes saem do estoque e se decide a medida dela (hoje o estoque só conhece metros).

  **Seed de desenvolvimento** (decidido em 28/10/2026, antes da 2/5, porque a rede cita grupos que o banco dev não tinha): `bin/rails dev:semear` cria os grupos da rede e o Papel, com alguns materiais cada, sem saldo nem preço; faz um backup antes, **só acrescenta** (o que existe não muda) e só roda em desenvolvimento. O `db/seeds.rb` continua vazio: nenhuma instância nasce com eles.

  A **2/5** (a rede, decidida em 29/10/2026): `config/dublagens.yml` com uma ligação por par de grupos, **sem ordem** (decisão 2); a situação, por ligação, **substitui** os ligantes normais, e a que não é citada segue os normais (decisão 3); um grupo citado e não cadastrado é **aviso** na página, nunca erro (decisão 1); a primeira versão traz os pares de Oxford (com Oxford, Microfibra, Cetim, Lona e EVA) e a Espuma na cola, com o que foi chutado marcado "a confirmar" (decisão 4: filme dubla antes, cola depois; "vai frequência" restringe a filme 35 µm, "tecido molha" troca por filme PU). A página **Rede de dublagens** (a partir de Grupos) é só leitura e só da equipe. **Para depois:** um seed de produção, o catálogo inicial de grupos de uma instância nova (ideia do usuário em 29/10/2026, sem decisão).

  A **3/5** (a construção e o preço, decidida entre 30/10 e 02/11/2026): a construção é um registro próprio, com as camadas em ordem, os ligantes, a situação e o preço final, **ligado a um material novo do tipo "dublado"**, criado ao salvar, que leva o preço final como preço por metro (decisão 1). O **dono fica na construção**: ela pode ter um cliente, e cada camada diz se é da empresa ou dele; com alguma camada do cliente, a construção e o dublado são dele (decisão 2). O dublado pega da superfície o grupo e a cor e tem a **largura da camada mais estreita** (decisão 3). Cada ligação **escolhe um material ligante** entre os que a rede permite na situação; sem nenhum cadastrado que sirva (a cola, até a 5/5), fica "a escolher na 5/5" (decisão 4). **Tudo muda enquanto o dublado não tem uso**; com movimento de estoque ou item de pedido, só o preço final (decisão 5). O preço sugerido soma as camadas da empresa, os ligantes e o serviço por ligação (novo parâmetro em Parâmetros › Dublagem). As telas Construções e Nova construção (a partir de Materiais) são só da equipe; a construção vai para a lixeira. O nome do dublado nunca leva o nome do cliente, porque a lista de materiais é de todos.

  A **4/5** (o item do pedido com a construção, decidida em 02/11/2026): a estampa continua obrigatória — o item sem estampa é a venda de tecido, adiada com ela (decisão 1). O item **mantém a superfície** (o material em que a arte é estampada) e ganha uma **construção opcional**, entre as que têm aquela superfície por cima (decisão 2). Só servem as **da empresa ou do cliente do pedido**, e o **cliente final escolhe** no rascunho dele, sem ver as camadas nem os ligantes (decisão 3). O dublado é cobrado como **"Material dublado"**, sempre pelo **preço final da construção**, sem olhar de quem é o tecido do pedido (decisão 4). Trocar a superfície tira a construção que deixou de servir; uma construção na lixeira ou de outro cliente vira pendência do cliente, e uma sem preço final, da fábrica. A equipe vê no item se a rede dubla antes ou depois da estampa; um item que aponta para a construção também a deixa "em uso".

  A **5a** (as ordens de dublagem, decidida entre 03 e 04/11/2026): a 5/5 virou **5a** (dublar antes da estampa, pelo estoque) e **5b** (a etapa Dublagem no próprio pedido e a cola). Três momentos: **antes** — o dublado é feito fora do pedido, vai para o estoque e uma ordem junta vários pedidos; **em paralelo** — a etapa Dublagem do pedido roda junto com a Impressão, e a Calandra espera as duas (como a Estamparia espera a Impressão e o Corte); **depois** — a etapa espera a Calandra (a cola). Na rede, o `dubla` ganharia `paralelo` na 5b — **revisto em 08/11/2026**: o paralelo é deduzido da chave e a rede fica só com antes/depois (5b, Q5a, abaixo); os antes/depois de hoje foram **confirmados** pela fábrica (04/11) e deixaram de ser "a confirmar". Na 5a, o item cuja construção dubla toda antes tira **o dublado** do estoque na confirmação, do dono da construção, e a Calandra imprime sobre ele. A página **Dublagens** (a partir de Materiais) mostra **em aberto** (a falta de dublado dos pedidos confirmados, por construção e dono, menos o que já está em ordem) e as ordens **geradas, feitas e canceladas** (decisão 2a); vê quem tem estoque › ver, e gera, marca feita e cancela quem dá baixa nas etapas (`atualizar_producao`, decisão 3a). Feita, sai 1 m por metro de cada camada e de cada ligante, do dono certo, e entra o dublado; faltar componente **nunca bloqueia** — o saldo fica negativo, e antes aparece "falta componente" (decisão 4a). O pedido mostra **"Aguardando: dublagem"**, e a linha da Calandra "aguardando dublagem: N m", sem travar. **Máquinas** (decisão 6a, para uma etapa própria): a fábrica tem 4 calandras — 1 de estamparia, 2 de dublagem com filme e 1 de dublagem com cola —; um cadastro de máquinas com fila e a baixa dizendo onde foi feita vale para todas as etapas, e fica para depois.

  A **5b** (a dublagem no pedido, decidida entre 08 e 09/11/2026, desenhada no canvas "Telas da dublagem", prancheta "4 · Construção em etapas", hoje "4 · Construção em dublagens"): **dois PRs** — **5b1** o roteiro e as etapas, **5b2** a cola e a sua unidade (Q1a). A construção vira um **chaveamento em etapas** (no lugar da "vez" da Q3 anterior): cada coluna é uma etapa, cada card uma dublagem — em cima, ligante, embaixo, cada lado um material ou uma letra anterior —, com as letras **DUB-A, DUB-B…** pela etapa e de cima para baixo; o card mostra os preços de cada parte um abaixo do outro, como uma mini tabela, com o total por metro, e os chips "antes/depois da Calandra"; trocar ou tirar um material numa etapa refaz a chave (sem a Napa, DUB-A junta com DUB-B). O **paralelo é deduzido da chave** e a rede fica só com antes/depois (Q5a): uma letra sem a superfície, ou com ela e um par "antes", roda junto com a Impressão; um par "depois" espera a Calandra. Uma construção **toda "antes"** segue pelo estoque, como na 5a; com **algum "depois"**, o pedido faz todas as letras, sem intermediário no estoque (Q6a). Etapas **Dublagem** e **Dublagem final**, uma linha por item × letra (Q7a). A confirmação tira cada camada e ligante, 1 m por metro, do dono; faltar trava **só aquela letra** (Q8a). Um setor "Dublagem", uma fila, um ritmo por etapa (Q9a). O **limite de camadas sobe** (o número fica para o plano da 5b1). Um par que a rede não tem aparece no card, em vermelho, com "Adicionar à rede". A **rede editável vem antes da 5b1** (Q10c).

  A **rede editável** (decidida em 09/11/2026, antes da 5b1, desenhada no canvas "Telas da dublagem", prancheta "Rede editável — C"): a rede sai do YAML para o **banco** — cada ligação com os grupos pelo cadastro (`GrupoMaterial`), as situações numa tabela própria e editáveis; um grupo que falta é criado (Q1a). Quem edita: uma ação nova na grade de Funções, **"Editar a rede de dublagens"** (Q2a). A construção **guarda o momento** de cada dublagem ao salvar: mudar a rede vale para as construções novas ou fora de uso; as em uso ficam como estão e mostram "a rede mudou" (Q3a). A edição é **uma página por ligação** (Rede › Oxford › Oxford com Espuma), com o formulário inteiro, "Onde ela é usada" e o histórico — melhor no celular (Q4c). No card da construção, um mini formulário **"Adicionar à rede"** (o par, o momento, o ligante, lado qualquer) e depois o link "ver na rede"; o histórico diz "criou a partir da construção" (Q5a). Um bloco **Situações** na página da rede (+ Situação, renomear, lixeira), com a mesma ação (Q6a). **Dois PRs** (Q7a): **1/2** o banco, a migração e o momento guardado na construção, sem mudar a tela (a página continua só leitura, agora do banco); **2/2** a edição. A rede inicial vira `db/seeds/rede_de_dublagens.yml`, e `bin/rails rede:importar` **só acrescenta** o que falta, nunca muda uma ligação que existe (Q8a): a migração rodou no banco do dev; o `bin/e2e` roda no de teste; uma instância nova recebe pelo `db/seeds.rb`, uma vez, quando o banco é criado.
  - **1/2** (09/11/2026): tabelas `ligacoes_dublagem` (o grupo de cima primeiro — o lado é dele), `ligantes_da_ligacao` (os normais sem situação; os de uma situação no lugar deles) e `situacoes_dublagem` (a construção guarda a chave); `camadas_construcao.dubla` guarda o momento de cada base. Com os grupos no cadastro, o aviso "não cadastrado" deixou de existir; ficam os avisos de papel. No RSpec, a rede é importada pelos specs que dublam (`spec/support/construcoes.rb`), não pela suíte toda: vários specs criam "Oxford" por conta própria.
  - **2/2 dividida (10/11/2026, Q2a):** **2/2a** a ligação, **2/2b** as situações (o bloco Situações e a regra para uma situação em uso). O **"Adicionar à rede" no card da construção vai para a 5b1**, quando o card nasce; na 2/2 a ligação nova sai do **"+ Ligação"** da página da rede (Q1a).
  - **2/2a** (decidida em 10/11/2026): a página da ligação como a prancheta C, mas os **grupos só se escolhem ao criar** — numa ligação existente aparecem como texto; outro par é outra ligação (Q4a). O **histórico** guarda uma linha por vez que se salva: quando, quem e o que mudou, campo por campo, em texto escrito na hora ("dubla antes → depois; tirou o ligante Filme 25 µm"); "criou", "mandou para a lixeira" e "restaurou" também (Q3a). **Lixeira com aviso antes**: a confirmação, na própria página, lista as construções que usam a ligação; as em uso continuam, as sem uso deixam de passar até trocar a camada; restaurar devolve tudo (Q5a). **"A rede mudou"** numa construção em uso quando o momento guardado não é o da rede, a ligação foi para a lixeira ou o ligante não é mais permitido — na linha da ligação da construção (com "ver na rede"), como selo na lista de construções e no "Onde ela é usada"; a construção em uso deixa de ser conferida contra a rede atual, então o preço final sempre salva (Q6a). A ação **"Editar a rede de dublagens"** sozinha cria, salva e manda para a lixeira (ver continua sendo estoque › ver, da equipe); sem ela a página é só leitura; restaurar segue o nível da Lixeira; a função padrão Admin já vem com ela (Q7a). As micras se digitam como "25, 35" (lista), "35 ou mais" (mínimo) ou vazio (qualquer); "a confirmar" ganhou as quatro marcas (ligantes, antes/depois, situações, lado) no lugar da caixa única da prancheta.
  - **2/2b** (decidida em 10/11/2026, prancheta "2/2b · Rede: bloco Situações"): **sem lixeira** — remover foi deixado de lado; uma situação que nenhuma ligação cita não muda nada. O cartão **Situações** no fim da página da rede: cada uma com quantas ligações muda e quantas construções a usam, **Renomear** na própria linha e **"+ Situação"**, com a mesma ação da ligação. A chave nasce do primeiro nome e nunca muda. **Renomear muda o nome das construções sem uso**; as em uso ficam como estão (Q1b). O **histórico** fica no cartão, recolhido (Q2a). Uma situação que ainda não muda nenhuma ligação **aparece** na montagem da construção, com a nota "ainda não muda nenhuma ligação" (Q3a).
  - **5b1 dividida em três PRs (10/11/2026, Q1c):** **5b1a** a construção em dublagens, **5b1b** o "Adicionar à rede" no card, **5b1c** as etapas no pedido (Dublagem e Dublagem final, as linhas item × letra, a confirmação camada por camada, a trava por letra, o setor, a fila e o ritmo). As colunas da construção se chamam **dublagens**, não etapas — "etapa" fica para os setores do pedido (Q0): "1ª dublagem · materiais", "2ª dublagem", "3ª dublagem · final"; a prancheta virou "4 · Construção em dublagens".
  - **5b1a** (decidida em 10/11/2026): a chave **é montada à mão** — cada card escolhe em cima e embaixo, um material ou uma letra anterior solta; nada se junta sozinho. Cada junção entre duas camadas vizinhas é uma dublagem, e a camada guarda em qual (`camadas_construcao.ordem_da_dublagem`; as que existiam ficaram com a pilha de cima para baixo). A coluna do card é **deduzida**: uma depois da letra mais recente que ele usa; uma letra que pula coluna aparece como "segue" (Q4a). Um botão **"+ Juntar"** abaixo da chave cria um card cujos lados oferecem as letras soltas e os materiais; a letra escolhida vira referência com × para soltá-la; "+ Par de materiais" na 1ª coluna (Q6a). O **limite de camadas** vai para Parâmetros (seção Dublagem), começando em 8, mínimo 2 (Q2d); baixar é **recusado** enquanto houver construção ativa maior, e Parâmetros diz quais (Q3c). O corte transversal desenha **todas as camadas da mesma altura** — o cadastro não guarda espessura (Q5a). Um par fora da rede aparece em vermelho no card, só avisando, até a 5b1b. Para o Painel na 5b1c, a proposta (ainda a decidir lá): colunas Dublagem ao lado da Impressão e Dublagem final depois da Calandra, a célula contando letras feitas, as letras no caminho da faixa e em "N itens", a aba Dublagem com as duas etapas.
  - **5b1b** (decidida em 11/11/2026): o "Adicionar à rede" na caixa vermelha do card oferece o momento e **só o grupo do ligante** (Filme, Filme PU, Cola…, qualquer micras); o material se escolhe depois, no card (Q1b). A ligação criada assim nasce com o momento e os ligantes **"a confirmar"**, para quem cuida da rede revisar (Q2a); o histórico diz "criou a partir da construção". Sem a ação "Editar a rede de dublagens", a caixa só avisa.
  - **5b1c dividida em três PRs (11/11/2026, Q1b):** **5b1c1** o roteiro no pedido (as etapas Dublagem e Dublagem final pelo `quando`, as linhas item × letra, a espera de linha para linha, a baixa, a saída do estoque camada por camada); **5b1c2** o Painel e a fila (a prancheta, as colunas, a aba Dublagem, o ritmo); **5b1c3** a trava por falta de material só da letra. Na 5b1c1, a baixa da Dublagem **não acerta o estoque** — só registra os metros feitos; a confirmação já tirou 1 m por metro de cada camada e ligante, e a perda fica para depois (Q2a). **5b1c2 decidida (11/11/2026):** duas colunas no Painel, Dublagem depois da Impressão e Dublagem final depois da Estamparia (Q1a); um setor só, "Dublagem", com as duas etapas na mesma fila, aba, linha da Linha do tempo e parada (Q2a); na fila da Dublagem a final entra quando a Calandra termina, sem segurar quem já pode começar (Q3b); a fila nomeia cada letra com o pedido, `#7674gj44|DUB-A` (Q4). Antes dela, uma ligação passou a poder dublar antes **e** depois da estampa, a construção escolhendo no cartão (#207).
  - **5b2 decidida (12/11/2026), em dois PRs:** a **unidade fica no grupo** — metros ou kg; a Cola conta em kg, os materiais dela sem largura e com o preço por kg (Q1a); o gasto por metro dublado é o **consumo em g/m²** do material da cola × a largura da construção (Q2a); o preço sugerido usa o preço por kg e o cartão mostra só "Cola R$ 3,02", como desenhado (Q3a); a cola **desconta mas não trava** — a falta é só aviso na letra e no Painel, o saldo pode ficar negativo (Q4b). **5b2a** o estoque em kg (grupo, cadastro, entrada, saldos, extrato); **5b2b** a cola na dublagem (consumo, preço, aviso sem trava).

  **Insumos** (decidido em 28/10/2026, antes da 2/5): o tipo do material diz a etapa que o gasta — Papel (impressão), Filme DTF (impressão), **Kraft (calandra)** e **Plástico de sucção (corte)**; nenhum insumo aparece onde se escolhe um tecido (o item do calçado, a cor lisa, o item de tecido, e depois a construção). O seed cria os dois grupos novos com um material cada. Descontar o kraft e o plástico nas baixas da Calandra e do Corte fica para uma decisão própria.

**Etapa 2.10 — Painel de produção.** Decidido em 04/11/2026, antes da Dublagem 5b, com o protótipo aprovado no canvas "Painel de produção". Uma página **Painel** (home da equipe; a limpeza das telas fica para o fim): cada pedido é uma linha, cada etapa uma coluna, desde os arquivos até a entrega.
  - **Q1a** previsão = o **prazo prometido** no pedido + a estimativa do sistema pelo ritmo das baixas; avisa o atraso. **Q2a** a linha é o pedido e abre os itens. **Q3a** clicar destaca o caminho nas colunas (o resto apagado) e abre uma faixa abaixo: %, início, previsão, prazo, atraso, trava, histórico, links.
  - **Colunas (Q4, Q5a):** Arquivos │ Comercial (aprovação + pedido) │ Material │ Dublagem │ Impressão │ Corte │ Estamparia (inclui a Calandra) │ Dublagem final │ Conferência │ Entrega; as vazias somem. **Q6a** a célula é cor por estado + texto curto, detalhe ao passar o mouse: feita, em andamento x/y com barra, programada, pode começar, travada, pendência, não tem, ainda não.
  - **Blocos (Q7):** Agora · Próximos de hoje por turno · Amanhã · por data até a última programada · Prontos sem programação · Pendentes de início; dentro do bloco, a urgência.
  - **Programação (Q8a, Q9a, Q9b a):** cada etapa do pedido é programada num turno; o sistema sugere pela **ordem de chegada** (a confirmação) e nunca fura a fila; a pessoa ajusta, o que está em execução não se move, e o movido entra depois dele. Antes de mover, uma janela de **impacto** mostra os pedidos empurrados (previsão de → para, o prazo de cada um); motivo obrigatório só se alguém passa do prazo; o movimento fica no histórico de cada afetado. Ação nova "programar produção" em Funções, separada de `atualizar_producao`.
  - **Turnos e ritmo (Q10a, Q11a):** o dono cadastra os turnos em Parâmetros (nome, horário, dias); Agora = o turno do relógio; dias sem turno são pulados. Ritmo por etapa informado pelo dono, substituído pelo medido (baixas por turno) quando houver dados; por máquina depois.
  - **Q12b** página nova com a permissão e a visibilidade dos Pedidos (o cliente final vê só os seus, sem a programação dos outros); ao vivo pelo canal que já existe; no celular a coluna do pedido fica fixa.
  - **Q15a virada de turno automática:** o não feito passa para o turno seguinte na frente da fila (o parcial leva só o resto), marcado "veio de ontem · Tarde" / "adiada N turnos", no histórico de cada empurrado, com aviso no topo de quem passou do prazo.
  - **Q16a** o painel mostra só o Agora e o futuro. Ao abrir um pedido, a faixa traz o **eixo do tempo daquele pedido** (linhas = etapas, colunas = turnos): tracejado = o programado, cheio = feito/rodando, setas = virada/movimento, linha do prazo, losango da previsão, "mostrar quem cruzou" (os outros pedidos, em laranja). O resumo por turno vai para os relatórios de produção. O setor é um filtro opcional (Todos | Dublagem | Impressão | Corte | Estamparia | Conferência | Entrega). Uma segunda tela "por turno" foi testada e **descartada**.
  - **Série (Q13a):** **1/4** só leitura — `confirmado_em` e o prazo, colunas, células, clique com caminho e faixa, blocos pela situação; **2/4** turnos, ritmo, previsão, aviso de atraso; **3/4** a programação na mesma tela (sugestão, arrastar, impacto, motivo, histórico, blocos por turno e data); **4/4** Dublagem 5b (a cascata rede → construção → pedido item, com o paralelo; o roteiro decidido em 08–09/11/2026 como chaveamento em etapas — ver a 5b na Etapa 2.9 —, depois da rede editável).
  - A **1/4** (05/11/2026): os blocos pela situação (Em andamento, Prontos para começar, Pendentes de início, Entregues de 7 dias), a previsão "—" até a 2/4, o prazo editado pela equipe no pedido mesmo depois de confirmado. **Desempenho** (decidido em 04/11/2026, opção a): medido no dev, 16 pedidos levavam 1,8 s e 2.300 consultas — cada etapa remontava as linhas e havia uma consulta por arquivo para a peça; agora cada pedido calcula suas etapas uma vez, as baixas vêm numa consulta, e só a linha que muda é trocada ao vivo (~255 ms). Cache das linhas só se voltar a ficar lento. Detalhes em `docs/dominio/producao.md`.
  - **Reposição no Painel** (decidido em 05/11/2026, opção a, num PR depois do 1/4): a reposição em produção é uma **linha filha** recuada, dentro da linha do pedido original ("↻ reposição de #… · N peças"), no bloco, na ordem e com o prazo do original; contadores, filtros e setores veem o par como um pedido. A Entrega do original fica **travada "espera reposição"** enquanto ela não é entregue. A que ainda junta peças (rascunho) não é linha: o original mostra o selo "↻ juntando reposição: N peças" e a faixa leva ao resumo para "Gerar reposição". Entregue o original (assim mesmo) ou excluído, a reposição volta a ser uma linha própria. Descartadas: linhas separadas só ligadas (b) e a reposição só dentro das células do original (c). O **%** do original soma as linhas das reposições (decidido em 05/11/2026, opção a): não chega a 100% enquanto há peças sendo refeitas, e a faixa mostra os dois à parte; descartados travar em 99% (b) e "100% ↻" (c).
  - **Linha do tempo** (decidido em 05/11/2026, inspirada na Lineup do Basecamp): uma **segunda visão** na mesma página Painel, com a chave "Etapas | Linha do tempo" — Etapas responde *onde está e o que fazer agora* (por turno, com todas as ações); a Linha do tempo, *o que vem pela frente* (por dia, **só leitura**): cada pedido uma barra do início à previsão (feito, previsto, depois do prazo), o ◆ do prazo, a linha de agora, os grupos "Em produção e na fila", "Sem previsão" e "Entregues", e a carga por etapa embaixo (só o dia corrente passa de 100%: o turno atrasou; a fila nunca põe mais do que o ritmo). Clicar abre a mesma faixa. Voltar no tempo mostra só o registro (Q16a). Marcadores da empresa (coleção, parada, feriado, fechamento do mês), só do dono; o "sem turno" é a própria exceção de calendário dos turnos. Protótipo no canvas "Painel de produção".
  - **Fila de cada etapa** (decidido em 05/11/2026, opção a): na aba do setor, a visão Etapas vira a **fila numerada daquela etapa** (1º, 2º…), em três níveis — a faixa escura do dia (azul = hoje; "hoje / amanhã / em N dias"), a faixa clara do turno (horário, "em execução", carga x de y) e a linha só com o horário dentro do turno e a duração; o prazo do pedido com o selo da folga (verde / laranja / vermelho); "espera Impressão (até 11:30)" quando a etapa anterior não acabou; "Sem previsão" no fim. ↑ ↓ trocam a ordem com a janela de impacto e o motivo (Q9b) — na 3/4; na 2/4 só para ver. **Guardadas para o futuro** (05/11/2026): as filas de todas as etapas lado a lado (b, um dashboard de setor) e as raias por etapa no tempo (c, um resumo geral).
  - **2/4 em três PRs** (decidido em 05/11/2026): **2/4a** turnos, calendário e ritmo em Parâmetros, e o turno de agora no topo do Painel; **2/4b** a fila por etapa e a previsão, o atraso, os blocos no tempo, a fila da aba (só ver) e os contadores; **2/4c** a Linha do tempo. Decisões: previsão = **fila por etapa na ordem de chegada** (Q1a; cada etapa enche os turnos pelo ritmo, só começa quando as que ela espera terminam); ritmo **por hora** (Q2a) e **por tipo × etapa** (Q3a), uma fila por etapa em que cada pedido ocupa o tempo do ritmo do seu tipo (Q4a; máquinas depois); o **medido** substitui o informado com 5 turnos ou mais nos últimos 30 dias, salvo "fixar o informado" (Q5a); a 2/4b já traz os **blocos no tempo** (Q6a); exceções de calendário para a fábrica ou uma etapa, no dia ou num turno (Q8a); feriados nacionais sugeridos, o dono confirma (Q9a); turno pode passar da meia-noite, é do dia em que começa (Q10a). O app passou a rodar no horário de Brasília (rodava em UTC). Detalhes em `docs/dominio/producao.md`.
  - **Ritmo do Corte e da Estamparia do calçado** (decidido em 06/11/2026, num PR próprio, a 2/4a2, A7a): a Estamparia em **m/h de papel impresso** (A1a); o Corte é o **tempo da máquina** — a linha de corte (contorno + camadas **Cut**, A3) na velocidade, a **pinça** por furo (camadas Hole), o **preparo** por metro de tecido, o **recolhimento** por peças e a **troca** a cada mudança de material, também entre pedidos seguidos da fila (A6b); padrões 100 mm/s, 2 s, 5 min, 50 peças/min e 10 min, editáveis na página de ritmos (A4a). O medido do Corte é o **aproveitamento** da máquina no turno (A5a). Detalhes em `docs/dominio/producao.md`.
  - **Decisões da 2/4b** (06/11/2026): entram na fila os confirmados; a falta de material trava **só a etapa que gasta aquele material** e as que esperam por ela (sem tecido, a Impressão roda e o Corte espera), e rascunho/enviado ganham a previsão "se confirmar agora", calculada à parte sem empurrar ninguém (Q1c); etapa sem ritmo = sem previsão dali em diante, dizendo o que falta (Q2a); o bloco do pedido é **a próxima vez que alguém mexe nele** (Q3a); o cliente final vê a previsão por dia, sem fila, turnos nem setores (Q4a); a página se refaz sozinha quando a fila muda, mantendo o que estava aberto (Q5a); contadores "atrasados" e "vão atrasar" e o selo da folga no prazo (Q6a). Implementada (06/11/2026): a fila é **por setor** (a coluna do Painel; a Calandra do tecido fica na fila da Estamparia) e em ordem estrita de chegada; a fila do setor mostra as horas usadas de cada turno; o pedido só com a entrega pendente fica em "Agora"; a linha do pedido sozinha (`/painel/pedidos/:uuid`) saiu, porque a página inteira se refaz. Detalhes em `docs/dominio/producao.md`.
  - **Decisões da 2/4c** (07/11/2026): só a visão Linha do tempo; os **marcadores da empresa** (coleção, fechamento do mês, "+ Marcador") ficam **para depois da série**, e as exceções do calendário já aparecem como dias sem turno (Q1c); a carga de hoje conta **só do agora em diante** e nunca passa de 100% — o "turno atrasou" vem com a programação guardada, na 3/4 (Q2a); a janela de 14 dias vem do servidor, com a visão e a semana no endereço, e o passado mostra só o registro (Q3a); o cliente final vê a Linha do tempo dos seus pedidos, sem a carga por etapa (Q4a); a faixa ganha a linha do tempo do pedido (etapas × turnos), sem o tracejado, as setas e o "quem cruzou", que dependem da 3/4 (Q5a); ordem padrão = chegada (Q6a); filtros, contadores e a aba de setor valem na Linha do tempo, e o setor deixa só a sua carga (Q7a). Implementada (07/11/2026): a janela começa 2 dias antes de hoje, rascunho e enviado ficam em "Pendentes de início", e os entregues da janela são só o registro, com link para o resumo. Detalhes em `docs/dominio/producao.md`.
  - **Decisões da 3/4** (07/11/2026): a programação guarda **só a ordem manual** (↑↓, com quem, quando e motivo) e, na 3/4b, **uma foto por turno** (o que a fila pôs em cada turno, gravada na virada: dá "veio de ontem · Tarde", "adiada N turnos", o tracejado, a carga acima de 100% e o aviso de prazo; fotos com mais de 7 dias podem ser apagadas); a fila continua calculada (Q1a). Em **dois PRs**: 3/4a mover, 3/4b a foto e a virada (Q2a). ↑↓ em cada linha da fila do setor abrem a **janela de impacto** (uma posição, com o campo "posição" para pular várias), Confirmar/Cancelar (Q3a). Histórico numa tabela própria, só da equipe, na faixa e no resumo; o cliente final lê no Histórico só "previsão mudou: qui 12/11 → sex 13/11 (reprogramação da fábrica)" (Q4c, com o texto da b). Entram no impacto **todos os pedidos cuja previsão piora**, em qualquer setor; o motivo é obrigatório só se alguém **passa a atrasar** (Q5a). Em execução = **só a etapa que já teve baixa** — o que a fila pôs no turno de agora mas ninguém começou ainda pode ser ultrapassado (Q6b). A linha movida tem selo, "voltar à ordem de chegada" por linha e "voltar tudo" no cabeçalho da fila (Q7c). Implementada a 3/4a (07/11/2026): a etapa não movida acompanha a etapa movida que ela espera; o aviso ao cliente só quando a previsão muda de dia. Detalhes em `docs/dominio/producao.md`.
  - **Decisões da 3/4b** (07/11/2026): em **dois PRs** — 3/4b1 a foto e a virada (marcas na fila, aviso no topo, histórico, cliente final, carga acima de 100%), 3/4b2 a faixa (tracejado, setas, "quem cruzou") (Q1a). A foto é tirada **no começo de cada turno** por um job a cada 5 minutos, uma por turno (o banco recusa a segunda); servidor desligado = turno sem foto; **no dev o job só é agendado com autorização** (`FOTOS_DA_FILA=1`), porque grava nos dados reais (Q2a). "Veio de" / "adiada N turnos" conta só o turno em que a foto dizia que a etapa **terminaria** e ela ficou aberta — "veio de hoje · Manhã · adiada 2 turnos" (Q3a). A virada **não muda a ordem**: o que veio já fica à frente de quem chegou depois; só um ↑ com impacto e motivo passa à frente (Q4a). Faixa no topo do Painel, só da equipe, durante o turno, com quem passou a atrasar na virada; clicar abre o pedido (Q5a). A virada registra no "Histórico da programação" e avisa o cliente final ("previsão mudou … (reprogramação da fábrica)") só quando a previsão **muda de dia**, numa tabela que não é apagada com as fotos (Q6a). A carga de hoje é a maior entre a da fila e a do que as fotos programaram para hoje e ainda não foi feito: acima das horas que restam, passa de 100% (Q7a). Implementada a 3/4b1 (07/11/2026). Detalhes em `docs/dominio/producao.md`.
  - **Decisões da 3/4b2** (07/11/2026): o tracejado da faixa é o **plano da primeira foto** de cada etapa depois da confirmação, guardado à parte (`PlanoDaEtapa`, uma linha por etapa) até 7 dias depois da entrega — a promessa original, não a foto do turno nem a mais antiga dos 7 dias (Q8a). "Mostrar quem cruzou" lista **quem empurrou o pedido e quem ele empurrou**, pelo ↑ (o movido e os empurrados) e pela virada (as etapas **à frente dele na fila** que não terminaram — as de trás só não terminaram também), com a causa e o dia, e marca as linhas desses pedidos em laranja (Q9a). Implementada (07/11/2026) como lista em texto — fora da forma da Q16a; a **3/4b3** (07/11/2026) a desenha como decidido: **uma raia laranja por pedido que cruzou**, abaixo das etapas, na linha do tempo da faixa, com as etapas onde cruzaram nos mesmos turnos e as causas na dica; a lista sai. Detalhes em `docs/dominio/producao.md`.
  - **Entregar pelo Painel** (05/11/2026): não estava no plano; ficaria para o fim da série. **Decidido em 08/11/2026** e feito antes da 4/4: o "Marcar como entregue" do resumo **na faixa** do pedido aberto e um **atalho na célula "pronto p/ entregar"** (Q1c), que pergunta na própria célula, "Entregar #1234? Sim / Não", porque a entrega não se desfaz (Q2a); entregue, a página se refaz sozinha, o que estava aberto continua aberto, e um aviso "#1234 entregue · ver em Entregues" fica uns segundos no lugar da linha (Q3a); **um pedido por vez**, sem entrega em lote (Q4a). Mesma rota, mesmo diálogo da falta de material, mesma permissão (Atualizar produção). Detalhes em `docs/dominio/producao.md`.

**Etapa 2.11 — Máquinas.** A decisão 6a da Dublagem (as 4 calandras), feita **inteira antes do assistente inicial** (Q1b, 20/11/2026), desenhada no canvas "Máquinas". Cada máquina diz **o que faz** — um trabalho físico, uma velocidade em cada (Q2a): Impressão em papel (calçado e tecido, a mesma velocidade; uma mais lenta para artes específicas é ideia para depois), Impressão DTF, Corte do calçado (os parâmetros da máquina de corte), Corte do DTF (un/h), Estamparia (m/h de papel), Calandra, Dublagem (e Dublagem final); uma máquina faz vários (a Calandra 2 calandra e dubla). A Conferência é feita por pessoas: continua só em Ritmos.
  - **Q3a** a fila é automática: uma por trabalho em ordem de chegada, cada peça na máquina que a termina primeiro; a aba do setor com uma raia por máquina; mandar para outra máquina à mão, com motivo e autor, como as trocas de posição. **Q4a** a baixa pede a máquina, já preenchida com a programada e trocável; o ritmo medido passa a ser por máquina; as baixas antigas, sem máquina, contam na etapa até a máquina ter 5 turnos. **Q5** a parada em cascata empresa › etapa › máquina: escolhe a etapa (máquina em branco = todas as dela) e, se quiser, uma ou mais máquinas dela; a Conferência para pela etapa. **Q6a** a aba do setor com a raia por máquina (as horas livres dela, mandar para outra); a grade do Painel por etapa, com a máquina no hover; na Linha do tempo a carga do setor soma e abre por máquina; a linha do tempo do pedido diz a máquina. **Q7a** um trabalho sem máquina funciona como hoje (o ritmo digitado); com a primeira máquina o informado vira a soma, e a linha de Ritmos fica só leitura, com "ver máquinas"; nada é migrado no dev. **Q8a** cada máquina de corte com os 5 parâmetros (em branco = o padrão), a troca de material e o aproveitamento contados por máquina.
  - **Q9a cinco PRs**, cada um com as telas no canvas antes: **1/5** o cadastro (Parâmetros › Máquinas, o informado = a soma, Ritmos só leitura); **2/5** a fila e a previsão por máquina, a aba com raias e mandar para outra; **3/5** a parada em cascata; **4/5** a baixa com a máquina e o medido por máquina; **5/5** o resto do Painel (hover, carga por máquina, linha do tempo do pedido).
  - **1/5 implementada (21/11/2026):** a lista "Por trabalho" e "As máquinas", uma página por máquina com o histórico, a lixeira. Até a 2/5, o Corte do calçado com duas máquinas ou mais divide a carga entre elas — 1 ÷ Σ(1 ÷ o tempo de cada uma), a mesma conta da soma em m/h. Detalhes em `docs/dominio/producao.md`.
  - **2/5 decidida (21/11/2026):** **Q1a** uma máquina que faz trabalhos de setores diferentes tem uma agenda só — as filas dos dois disputam o tempo dela por chegada, e a raia mostra o trecho do outro setor hachurado. **Q2a** sem ordem estrita, com ou sem máquina ("ordem estrita me incomoda"): a máquina livre pega a peça pronta mais à frente; quem espera outra etapa não segura ninguém e, pronta, entra no seu lugar da ordem de chegada; peça começada não é interrompida. **Q3a** mandar para outra máquina prende a peça nela até terminar, pela janela de impacto do ↑↓ (motivo se alguém passa a atrasar, Histórico da programação, "voltar ao automático"). **Q4** a aba na forma 4B: a lista de hoje com a coluna Máquina, as raias do turno em cima e chips de filtro. **Q5a** em dois PRs: **2/5a** o motor, as raias e a coluna (sem migração); **2/5b** mandar para outra máquina. Assumido: o ritmo medido, por etapa até a 4/5, divide-se entre as máquinas pela velocidade; a foto do turno e a virada seguem por setor.
  - **2/5a implementada (21/11/2026):** a fila por máquina (a que termina primeiro, na velocidade dela; o corte pelos parâmetros dela, com a troca pelo material dela), a fábrica montada num passo só pelo pronto, as horas do setor somando as máquinas, a aba com as raias, o filtro e a coluna Máquina.
  - **2/5b implementada (21/11/2026):** ⇄ manda a peça para outra máquina do trabalho pela janela de impacto; confirmada, fica presa nela até terminar ("● presa na …"), com a linha no Histórico da programação e "voltar ao automático"; uma máquina na lixeira solta as peças presas. `movimentos_da_fila` ganhou `de_maquina_id`/`para_maquina_id` (só colunas novas; backup `20261121-205506-antes-maquina-no-movimento`, rollback testado). Os lugares da fila passam a ser a ordem de início.
  - **3/5 decidida (24/11/2026), depois da 4/5:** **Q1a** a máquina parada para inteira (todas as etapas que faz); **Q2a** a presa e a começada esperam a máquina voltar; **Q3a** salva direto e o aviso lista quem passa a atrasar; **Q4a** o impacto fica guardado na parada (coluna JSON, para os boletins futuros); **Q5a** cria-se em Turnos e pelo ⏸ da raia (dono e programar produção); **Q6a** período de…até; **Q7a** "voltou a funcionar" guarda quando e quem, sem apagar. **Q8a** a 4/5 vem antes: sem a máquina na baixa, a fila não sabe onde está a peça começada. Canvas: pranchetas 6–8.
  - **4/5 decidida (24/11/2026):** **Q1a** a baixa manda — o resto da peça fica na máquina da baixa, e a fixação anterior passa para ela, com a linha no Histórico; **Q2a** uma máquina por baixa; **Q3a** o medido em cada máquina na lista de Máquinas, Ritmos soma; **Q4a** o fix vai para cada máquina. **Q5a** em dois PRs: **4/5a** a baixa com a máquina; **4/5b** o medido por máquina e o fix. Canvas: pranchetas 9–12.
  - **4/5a implementada (25/11/2026):** a baixa pede a máquina (uma por baixa, sugerida ao abrir o editor: a da última baixa, a presa ou a da fila); a peça começada fica na máquina da última baixa; a baixa noutra máquina que a presa move a fixação ("· pela baixa"). Migração: `baixas_producao.maquina_id`, `movimentos_da_fila.baixa_producao_id`, `trabalhos_da_maquina.fixar_informado` (só colunas novas; backup `20261124-235006-antes-maquina-na-baixa`, rollback testado).
  - **4/5b implementada (25/11/2026):** o medido por máquina × trabalho (as baixas com a máquina, 5 turnos; **Q1a** a máquina que fez dois trabalhos no turno reparte as horas pelo tempo de cada um na informada); o em uso de cada máquina: fixada > a medida dela > a da etapa repartida > a informada; o fix "usar a informada" na página da máquina, com o histórico; Máquinas com uma linha por máquina × trabalho; Ritmos soma as máquinas ("1 de 2 máquinas", "fixado em 1 de 2"). Sem migração.
  - **3/5a implementada (25/11/2026):** **Q1a** (25/11) em dois PRs — 3/5a o motor e a página de Turnos, 3/5b o Painel. A parada vai de…até e pode levar máquinas da etapa (cada uma inteira, também nas outras etapas que faz); a fila pula as horas da máquina parada, a presa e a começada esperam, as soltas vão para as outras; salvar calcula e guarda o impacto (`impacto` JSON) e avisa quem passa a atrasar; "voltou a funcionar" encerra de agora em diante, guardando quando e quem; criar e voltar com programar produção, remover e feriados só o dono. Migração: `excecoes_calendario.data_fim/impacto/user_id/voltou_em/voltou_por_id` e `excecoes_calendario_maquinas` (backup `20261125-134024-antes-parada-por-maquina`, rollback testado).
  - **3/5b implementada (25/11/2026):** o ⏸ na raia abre a janela da parada no Painel (etapa e máquina marcadas, de hoje até hoje, o aviso de quem espera antes de salvar), a raia parada diz até quando e tem "Voltou a funcionar", o cabeçalho conta as paradas, a presa e a começada dizem que esperam ("máquina parada"). **Q1a** (25/11): sem o "ia para a X; foi sozinha para a Y" (exigiria duas filas por carga). Sem migração.
  - **5/5 decidida e implementada (25/11/2026):** **Q1a** na Linha do tempo, o ▸ da linha do setor abre uma linha por máquina (fechada no começo, lembrada); **Q2a** a linha do tempo do pedido diz a máquina no nome da raia ("Calandra · Calandra 2"); **Q3a** a dica da célula da grade ganha a máquina e a situação dela ("presa na Calandra 2 · parada até qui 26/11"). Canvas: pranchetas 13–15. Turnos, o agora, a foto e a virada não mudam. Sem migração. **Com ela a série de máquinas (Etapa 2.11) termina.**

**Etapa 2.12 — Primeiros passos (decidida em 26/11/2026).** O sistema não começa vazio e ensina o próximo passo: o mapa das partes (`config/mapa.yml`, fonte única), as telas vazias, o assistente, dados de exemplo (no mesmo banco, marcados, mostrar/ocultar por pessoa, a fila real nunca conta o exemplo), a tela de boas-vindas com o play (balões que digitam e salvam o exemplo) e os tours por página. Seis PRs: **1/6** mapa e telas vazias · **2/6** assistente · **3/6** marca de exemplo · **4/6** exemplo por tipo · **5/6** boas-vindas e play · **6/6** tours por página. Detalhes em `docs/dominio/primeiros-passos.md`.
  - **1/6 implementada (26/11/2026):** `config/mapa.yml` (29 partes, 7 blocos) lido e validado por `MapaDoSistema`; `estado_vazio` em três tamanhos, com "o que vem antes" contado pelo `visiveis` e o primeiro que falta como ação principal; o vazio de filtro separado; 29 ícones em `icons/partes` (currentColor). Sem migração.
  - **2/6 dividida (26/11/2026):** **2/6a** o assistente (os passos numa lista — quantos são não está fechado —, o conteúdo em `config/assistente.yml`, cada passo grava ao avançar e só acrescenta, "Fazer depois" com o aviso no Painel, refazer em Parâmetros › Empresa); **2/6b** esconder o que não produz e "O que produzimos". Achado na instância de teste: a rede criava Filme pedindo gramatura — passa a usar as regras dos grupos do assistente; o filme do DTF ganha grupo próprio. Migração: `empresas.tipos_produzidos/tecido_de/assistente_passo/assistente_concluido_em` (backup `20261126-135741-antes-assistente`, rollback testado).
  - **2/6b implementada (02/12/2026):** `OQueProduzimos` esconde o que a fábrica não produz (menus, tipos de arte e de pedido, Parâmetros, ritmos, trabalhos de máquina); "O que produzimos" em Parâmetros › Empresa liga e desliga cada tipo, e desligar com pedido aberto é recusado dizendo quais (também no assistente). Nada é apagado. Sem migração. Detalhes em `docs/dominio/primeiros-passos.md`.
  - **3/6 implementada (02/12/2026):** a marca `exemplo` em clientes, moldes, arquivos e pedidos; `Visibilidade` esconde por pessoa (`users.mostra_exemplo`) e o cliente final nunca vê; banner com ocultar/mostrar e, para o dono, "Apagar o exemplo" (Lixeira). Os dados de exemplo vêm na 4/6. Detalhes em `docs/dominio/primeiros-passos.md`.
  - **4/6 em três PRs por tipo (02/12/2026):** botão "Criar o exemplo" (dono), enxuto, imagens em `config/exemplo/*.tif`. **4/6a** DTF (`CriarExemplo`, `ExemploDtf`, `ConfirmarPedidoSemCorte` extraído do controller) · **4/6b** tecido (implementada em 02/12/2026: `ExemploTecido`) · **4/6c** calçado (implementada em 02/12/2026: `ExemploCalcado`, `ConfirmarPedidoCalcado` extraído) · **4/6d** dublagem (implementada em 03/12/2026: `ExemploDublagem`, `ConstrutorDeExemplo` com as partes comuns, `construcoes.exemplo`).

**Etapa 2.13 — Pendências com responsável (proposta em 04/12/2026, a decidir; fecha a Fase 2 antes da Fase 3).** Hoje o sistema **calcula** pendências, mas ninguém é dono delas. Esta etapa as junta numa caixa por pessoa, para atribuir usuários a resolvê-las. Regra herdada da decisão de 26/09/2026: a pendência é **calculada** e **fecha sozinha** quando o arquivo resolve; só o responsável (e depois o tempo) é gravado. Inventário do que o código gera hoje (`PedidoBloqueiosService`, `PedidoBloqueiosDtf`, `PedidoBloqueiosTecido`, `BloqueiosDoClienteDoPedido`, `CelulaDoPainel`, `RegistrarBaixaService`):
  - **Pedido, qualquer tipo:** `pedido_sem_cliente`; `arte_de_outro_cliente`; `arquivo_excluido` (arte na lixeira); `arte_sem_cliente`; `zerado` (item com quantidade total 0).
  - **Pedido de calçado:** `sem_preco` (por molde); `sem_corte` (peça sem corte organizado); `sem_lado` (falta o lado D/E do corte); `sem_arquivo` (tamanho sem corte).
  - **Pedido DTF:** `sem_preco_dtf`; encaixe: `tamanho_sem_arquivo`, `sem_medida` (arquivo sem tamanho ou DPI), `nao_cabe`, `nao_cabe_em_pe`, `nao_cabe_girada` (marcar ou desmarcar Girar 90° na etiqueta).
  - **Pedido de tecido:** `sem_preco_impressao`, `sem_preco_dublado`, `sem_preco_tecido`.
  - **Painel:** célula `:pendencia` (algo a resolver antes de seguir) e `:travada` (espera outra etapa ou **falta de material**, com a entrada da falta).
  - **Cliente e galeria:** "Cortes não organizados" (sem molde ligado) na página do cliente; ícones do card (sem cliente, não organizado, cortes sobrepostos, sem preview do tamanho, falha de processamento).
  - **Arquivo recebido a destrinchar (decidido em 04/12/2026, a partir da análise Lacerda Andrade, branch `docs/analise-lacerda-andrade`):** uma segunda família de pendência, de **trabalho sobre o arquivo recebido**, não de bloqueio de pedido. Ciclo: **recebido** (o `.cdr`/`.ai` de montagem, com 16 a 33 fotos de solicitação dentro) → **destrinchar** (separar cada foto e dar a ela número e modelo) → **resolvido** (sobe o arquivo resolvido; recebemos a foto) → **produção** (criamos o arquivo de produção, por exemplo o TIFF gerado do `.cdr`). A pendência é **por foto** dentro do arquivo, não por arquivo: cada uma se resolve sozinha. Calculadas, como as outras: montagem sem fotos extraídas; foto sem arquivo de produção (hoje 9 de 244); arquivo de produção sem foto (43); ligação pela cor a conferir (distância acima de ~25, 3 hoje); montagem que não extrai (os `.ai` Zstandard do Cairo e do BRONK). Cada solicitação resolvida vira `Arte` + `Arquivo` + `AprovacaoArte`.
  - **A extração do `.cdr`/`.ai` é um job** (SolidQueue, nunca no request: AGENTS.md, "No PSD, TIFF, AI, EPS or PDF processing inside the web request"). Os scripts da análise (`cdr_bitmaps.py`, `ai_raster.py`, em Python) são a referência do que o job faz, mas o job entra pelo padrão de `docs/codigo/jobs.md` (transmite ao vivo depois de `reload`, falha em log de uma linha com uuid) e a ferramenta fica atrás de uma interface do projeto. Fecha a decisão em aberto "ferramenta de conversão para CDR" para este uso (extrair as fotos), sem decidir se o `.cdr` vira formato de arte.
  - **Arquivos complementares (decidido em 04/12/2026):** a montagem `.cdr`/`.ai`, as fotos extraídas dela e as **fotos do tênis aprovado** são **material de apoio**: ficam ligados à Arte, ao pedido ou ao cliente como referência, mas **não entram nas artes nem nos cortes** (não contam como `category: "artes"` nem `"corte"`, não aparecem na grade, no encaixe, na impressão nem em "Cortes não organizados", não geram bloqueio de pedido). Precisam de uma categoria própria, só de consulta (nome a definir, por exemplo `complemento`), com preview e download, sem etapa de produção. A Arte aprovada guarda a foto do tênis pronto para o operador conferir.
  - **Decisões a tomar (com a forma visual no canvas antes de construir):** (1) o responsável é por **tipo de pendência** (regra por função: preço → comercial, arquivo → arquivos, material → estoque) ou por **pendência avulsa**; (2) a caixa fica numa página "Minhas pendências" ou dentro do Painel; (3) pendências de arquivo e de cliente (fora de pedido) entram na primeira versão ou só as de pedido; (4) aviso ao responsável (cabo ao vivo) ou só a lista; (5) como a pendência se identifica (tipo + uuid do registro) para fechar sozinha. Série provável: 1/3 modelo único que lista todas as pendências calculadas (só leitura, "tudo o que está pendente"); **1/3 feito em 04/12/2026 (decisões 1–5 aceitas: por tipo, página "Pendências", só pedidos, só lista, tipo + uuid):** `PendenciasAbertas` (cinco áreas: preço, arquivo e corte, cliente, quantidade, material) e `GET /pendencias`, só equipe, link no menu; um tipo de bloqueio novo precisa de área em `PendenciasAbertas::AREAS` (um spec confere); **2/3 feito em 04/12/2026 (canvas aprovado; cascata decidida: área > função > pessoa, o mais específico ganha):** `ResponsavelDePendencia` (uma linha por área: função e, opcional, uma pessoa dela; pessoa que sai ou muda de função deixa a função inteira responder; sem função = "sem responsável"), editado num bloco da própria `/pendencias` por quem tem `gerenciar_usuarios`, filtros "Minhas" e "Sem responsável" e o responsável em cada pendência; 2/3 responsável por tipo e por pessoa; **3/3 feito em 07/12/2026 (canvas "Pendências 3/3" aprovado):** contagem das **minhas** no selo do link "Pendências" (some em 0), faixa na home (`arquivos/_minhas_pendencias`) só para quem tem pendência sua, e `/pendencias` abre em "Minhas" quando há alguma (`?ver=todas` mostra tudo); calculado uma vez por requisição (`MinhasPendencias`), só equipe, sem aviso ao vivo.

**Etapa 2.14 — Pendências de arquivo recebido (proposta em 07/12/2026, a decidir; entra antes da Fase 3).** Estende a caixa da Etapa 2.13 às pendências de **trabalho sobre o que chega**, não de bloqueio de pedido. Duas famílias agora, outras depois:
  - **Montagem do Corel (`.cdr`/`.ai`):** a família "arquivo recebido a destrinchar" já decidida na 2.13 (por foto dentro do arquivo; categoria `complemento`; extração em job). Detalhes na 2.13.
  - **Montagem do Corel, decisões (07/12/2026, canvas "Neajud 2.14 — Destrinchar montagem" aprovado, telas 1 e 2):** (1) a área nova **"Arquivo recebido"** da `/pendencias` é por **foto**, agrupada pelo arquivo recebido (não pelo pedido); (2) o responsável é a função **Designer**, pela cascata área > função > pessoa da 2.13; (3) a foto, ao ser **resolvida** (número, modelo e arquivo de produção ligados), cria na hora `Arte` + `Arquivo` + `AprovacaoArte`, sem esperar aprovação; (4) a categoria de só consulta se chama **`complemento`** (montagem original, fotos extraídas e foto do tênis aprovado); (5) a extração roda em job e usa **Python atrás de uma interface do projeto** (medido em 07/12: 0,5 s para 1 foto e 2,3 s para 8 fotos; `python3`, Pillow, numpy e `zstandard` entram como dependência de sistema, a justificar no PR); `.cdr` só de vetores ou `.ai` Zstandard sem o pacote viram a pendência "montagem que não extrai". **Em aberto:** o `.cdr` enviado pelo upload normal continua indo para `artes`; só a montagem enviada pela tela de pendências vira `complemento` (a confirmar). Série provável: 1/3 categoria `complemento` e upload da montagem; 2/3 job de extração e tela de destrinchar; 3/3 pendências por foto, estados e fotos do tênis aprovado.
  - **Montagem vetorial, a discutir quando chegar nessa fase (07/12/2026):** para a montagem que não extrai (`.cdr` só de vetores, `.ai` sem bitmap), a ideia é **gerar um preview do conteúdo inteiro** e **exportar por área**: o usuário desenha um retângulo sobre o preview, dá número e modelo, e o job renderiza só o recorte em alta resolução, que vira a "foto" resolvida (mesmo fluxo de ligar o arquivo de produção); várias áreas por montagem. Medido: os `.cdr` têm `previews/page1.png` de só 256 px (miniatura, não serve) e a máquina de desenvolvimento não tem renderizador de vetor. Caminho a testar: `libcdr-tools` (`cdr2svg`) + ImageMagick para o `.cdr`, Ghostscript ou Inkscape para o `.ai`; a fidelidade do `libcdr` (efeitos, transparência, PowerClip) precisa ser conferida nos arquivos reais antes de decidir. Entra depois da série 1/3 a 3/3 acima, com canvas próprio.
  - **Conversão da montagem para PDF (proposta em 08/12/2026, canvas "Neajud 2.14 — Baixar montagem em PDF", a aprovar):** baixar a montagem `.cdr` em **PDF** para seguir editando em outros programas. **Só PDF** (decidido em 08/12/2026: sem AI, sem EPS). Os conversores online exportam só a **página** e cortam o desenho, que passa dela (medido: `CONTORNO 40 41` tem página de 595 e desenho até 904; `VEGAS FEMININO` tem foto em x=-14 e até 1139). Caminho testado em protótipo, sem conversor genérico: `libcdr` (`cdr2xhtml`, SVG por página) → **enquadramento calculado pelo conteúdo**, não pela página → `cairosvg` (PDF vetorial: texto continua texto, fotos como imagem). Medido: saída completa e fiel nos 3 arquivos reais olhados; conversão em segundos. **Não provado:** efeitos (sombra, gradiente, PowerClip) — os arquivos testados não os têm e não há Corel aqui para comparar; objetos soltos muito longe da folha (página 2 da `SAPATILHA`) pedem uma regra; fontes que o servidor não tem (texto sobreposto no cabeçalho). Dependências de sistema: `python3-cairosvg`, `ghostscript`, `librevenge` e o **libcdr com patch do projeto** (`bin/instalar-libcdr`, issue #261, porque o libcdr do Ubuntu lê mal o CorelDRAW 18+: preenchimento deslocado e a arte do PowerClip numa lista que ele não desenha); o recorte do PowerClip é uma regra (maior contorno da página), não decodificado. Roda em **job**, depois do envio, como a extração (estados gerando, pronto, falhou); montagem antiga gera sob pedido. Botão "Baixar PDF" na página da montagem; a decidir se também no card do cliente. Entra como etapa própria, separada da 3/3.
  - **Envio de fotos pelo cliente (decidido em 07/12/2026):** cada foto recebida do cliente final vira uma pendência para a equipe tratar (dar número e modelo, ligar à Arte). Calculada e fecha sozinha quando a foto é tratada. **Primeiro pelo portal** do cliente final. **Depois, atalho na galeria do celular:** ao selecionar as fotos aparece a opção "Enviar para o Neajud" (compartilhamento do sistema, como PWA com Web Share Target; a decidir na hora, pois exige o app instalado e HTTPS). Quem é o responsável: a decidir, com a forma visual no canvas antes de construir.
  - **Outras famílias virão depois** (a listar pelo Dione); cada uma entra como tipo de pendência calculada, com responsável por tipo, como na 2.13.

## Fase 3 — Operação na nuvem (plano hospedado)

Cada cliente hospedado roda seu próprio Neajud Server; o servidor local (Fase 8) vem depois e roda o mesmo código. Nada de sistema multiempresa com `company_id` nas tabelas.

**Logs estruturados (decidido em 19/10/2026):** os logs em JSON entram aqui, quando houver onde lê-los; até lá, um log de falha diz o quê, de qual registro (uuid) e o erro, numa linha (AGENTS.md, Logging).

**Etapa 3.1 — Instância por cliente.** Um container por cliente, com SQLite e `storage/` próprios, criado automaticamente na assinatura. Endereço por cliente (ex: `empresa.neajud.com`). Deploy com Kamal. **Hospedagem do teste e da primeira nuvem (decidido em 14/12/2026): VPS da Hostinger** (4 GB de RAM; o Kamal só precisa de SSH e Docker); o Fly.io foi avaliado e descartado. Série: 1/3 imagem completa, 2/3 template do Kamal por cliente, 3/3 script de criação da instância.

**Etapa 3.2 — Limites por cliente.** Número máximo de jobs de processamento simultâneos, e memória e CPU limitadas por container, para um cliente não travar os outros.

**Etapa 3.3 — Armazenamento.** Franquia de armazenamento por plano, com cobrança do volume excedente. Versões antigas de arquivos podem ir para armazenamento mais barato (S3 compatível), sem deixar de existir.

**Etapa 3.4 — Backup.** Snapshots restic de cada instância em armazenamento separado, no mesmo formato do backup em disco do servidor local (Etapa 8.7). Backup diário com restauração testada antes do beta.

O GitHub produz as versões; a Neajud Cloud as entrega. Os servidores dos clientes nunca buscam nada direto no GitHub.

**Etapa 3.5 — Versionamento** (feita em 14/12/2026: `VERSION` 0.1.0, `Neajud.versao`, workflow `release-please.yml`). Versão semântica num único arquivo `VERSION`; release-please mantém o PR de release e o CHANGELOG a partir dos commits. Merge só com CI verde. Proteger a `main` no GitHub (bloquear merge com CI vermelho e push direto) exige o plano GitHub Team em repositório privado; até contratar, a regra é disciplina manual, como descrito no AGENTS.md.

**Etapa 3.6 — Workflow de release.** Ao criar a tag: testes e verificações de segurança; imagem Docker publicada no GHCR privado; assinatura com cosign; pacote offline (imagem + manifesto assinado) anexado à Release; aviso à nuvem registrando a versão no canal beta. A promoção de beta para estável é manual, no painel da nuvem. O GHCR mantém só as últimas versões.

**Etapa 3.7 — Cobrança manual.** No início, a cobrança é feita fora do sistema; a cobrança automática vem na Fase 7.

**Requisitos:**

- Servidores no Brasil, de preferência, e contrato de tratamento de dados para a LGPD.
- Uploads retomáveis desde o início, porque todo arquivo passa pela internet do cliente.
- A interface avisa que, no plano hospedado, a produção depende da conexão da empresa.

## Fase 4 — Lançamento beta

2 ou 3 clientes, começando pela sublimação. Cada instância começa vazia e o cliente sobe tudo de novo (sem migração dos dados atuais, decidido em 30/09/2026). Cada um numa instância da Fase 3, com backup diário e cobrança manual.

## Fase 5 — Catálogo versionado com herança

O catálogo é uma árvore de moldes (base → variações) com versões imutáveis. Nesta fase ele é construído dentro de cada instância, com o formato já pronto para ser publicado no catálogo compartilhado da Fase 9. Revisada em 29/09/2026: a herança é entre moldes (a variação que muda o corte de uma parte); a Referência agrupa artes e fica fora do versionamento.

**Etapa 5.1 — Versões imutáveis.** O Molde passa a ter versões numeradas (as colunas já existem desde a 1.1). Uma versão publicada nunca muda; editar cria um rascunho, e publicar cria a versão seguinte. Pedidos guardam a versão exata que usaram, e cada arte guarda a versão do corte para o qual foi feita.

**Etapa 5.2 — Variação de molde com herança.** Um molde variação aponta para a versão exata da base (outro molde, sem limite de níveis) e guarda só as diferenças. As diferenças possíveis:

- **substituir** uma parte herdada (a Lateral do 002-TNS Furado);
- **acrescentar** uma parte nova;
- **remover** uma parte herdada, como registro explícito e reversível;
- **reagrupar** os cortes de uma parte (pares na base, número a número na variação).

Ao publicar, a composição final (lista resolvida de partes, cortes e tamanhos) é calculada e gravada junto com a versão. Consultas leem esse retrato, nunca percorrem a cadeia.

**Etapa 5.3 — Alertas de atualização.** Quando a base publica uma nova versão, cada variação dependente recebe um alerta. Ao adotar:

- partes herdadas atualizam sozinhas;
- partes substituídas aparecem lado a lado ("a base mudou a lateral; manter a sua?");
- partes novas da base aparecem para o dono decidir.

As atualizações descem um nível por vez: a variação B só é alertada quando A adota e publica. B vê apenas uma informação de que a base original tem atualização pendente na sua fonte.

**Etapa 5.4 — Visibilidade e linhagem.** Cada molde tem autor (empresa) e visibilidade: público, parceiros convidados ou privado. Derivar exige acesso à versão de origem. Cada variação mostra a linhagem até o molde de origem.

**Critérios:** herança resolvida corretamente com substituição, acréscimo, remoção e reagrupamento em cadeias de 3 níveis; variação que reagrupa cortes resolve o corte certo para cada tamanho; versão publicada não pode ser alterada; alerta gerado para cada dependente direto.

## Fase 6 — Estampas e Artes

A Estampa é o material de origem do cliente; a Arte (hoje `Arquivo`) é o arquivo de produção derivado dela.

**Etapa 6.1 — Estampa.** Nova entidade, versionada, pertencente a um cliente. Aceita vários arquivos de qualquer tipo: fotos, arquivos gráficos, PDFs de instruções. Um recorte é guardado como marcação de área sobre o arquivo original, sem duplicá-lo.

**Etapa 6.2 — Ligação Arte → Estampa e Corte.** Cada Arte registra, quando houver, a versão da estampa de origem, e sempre o corte (com sua versão) a que se destina: uma arte por corte + referência + nome, com um arquivo por tamanho do corte. Uma estampa gera várias artes. Quando a estampa ou o corte ganham nova versão, as artes afetadas recebem alerta para refazer.

**Etapa 6.3 — Origem e saídas.** A Arte tem um arquivo de origem (PSD, CDR, AI, PNG, TIFF, JPG) e saídas de produção geradas para o seu corte: TIFF em ultra resolução e JPG compactado para bitmaps, PDF para vetores. As saídas são geradas em job, nunca no request.

**Etapa 6.4 — Camada de processo.** Criar o conceito de Processo (sublimação, frequência, bordado, silk). Artes, tempos e materiais pertencem a um processo e referenciam a parte do catálogo pelo UUID. Separar do código o que hoje é específico de sublimação. O DTF (Etapa 2.6) entra antes, como o primeiro trabalho fora do calçado com corte; aqui ele passa a ser um processo como os outros.

**Segurança de arquivos:**

- Só tipos conhecidos, identificados pelo conteúdo e não pela extensão, são processados; o resto é guardado como anexo, sem ser aberto.
- Prévias de PDF, EPS e AI (que passam pelo Ghostscript) rodam em processo isolado, com `-dSAFER` e limite de tempo e memória.
- CDR exige ferramenta própria de conversão; validar antes de prometer o formato.
- Uploads grandes usam protocolo retomável (ex: `tus`), já pensando no acesso remoto da Etapa 8.10.

## Fase 7 — Nuvem: contas, cobrança e suporte

A Neajud Cloud é um app Rails separado (`neajud-cloud`). Sem ela, o servidor continua funcionando; perde apenas os recursos de nuvem. É também onde fica a área de super-admin do Neajud: preços dos planos e o catálogo oficial (produtos, modelos com abreviação e grade), que até lá vem junto com o sistema.

**Etapa 7.1 — Identidades.** Todos os usuários têm conta na nuvem. Na nuvem, o login acontece na Neajud Cloud e a pessoa é enviada à instância da empresa já autenticada; o admin convida por e-mail e o funcionário cria a própria senha. Isso substitui o login local de cada instância (Etapa 0.5), mantendo pessoa, vínculo e perfis. Na rede de produção (Fase 9), a mesma conta troca de empresa pelo cabeçalho, e quem é convidado por outra empresa entra com a conta de parceiro gratuita (Etapa 9.2).

Quando o servidor local chegar (Fase 8), vale também a parte offline: o servidor mantém cópia sincronizada de usuários, perfis e hashes de senha, e autentica offline contra ela.

- Sem internet: admin cria o usuário localmente e recebe um código de acesso temporário; o convite é enviado quando a conexão voltar.
- Bloqueio feito no servidor local vale na hora e derruba sessões; bloqueio feito no site só chega quando o servidor reconectar, e o site avisa isso. Em conflito, o bloqueio vence.
- Sempre existe um administrador de emergência local.

**Etapa 7.2 — Painel de suporte e impersonação.** Painel na Neajud Cloud, restrito à equipe do Neajud, com a lista de todas as pessoas (busca por nome, e-mail ou empresa), seus vínculos e perfis, último acesso e situação do plano. Cada vínculo tem o botão "Entrar como".

- A nuvem gera um token assinado, válido por poucos minutos, com quem impersona, quem é impersonado e a empresa. A instância confere a assinatura e cria uma sessão marcada como impersonada. Nenhuma senha é usada.
- Faixa fixa no topo durante toda a sessão: "Você está como [nome] (suporte) · Sair".
- Toda ação é registrada com o autor real e o usuário impersonado.
- Sessão com limite de 1 hora.
- Bloqueado durante a impersonação: trocar senha, e-mail ou 2FA, alterar cobrança e aprovar arte como cliente final.
- O dono da empresa é notificado de cada acesso, e o acesso está declarado nos termos de uso.
- Credenciais da equipe com 2FA por chave física, uma conta por pessoa.
- No servidor local, só funciona pelo túnel, com o acesso liberado pelo cliente.

**Etapa 7.3 — Cobrança automática.** Substitui a cobrança manual da Etapa 3.7 (valor, teste grátis e gateway ainda em aberto).

## Fase 8 — Servidor local e launcher

Lançados juntos, depois da nuvem. O cliente grava uma ISO num pendrive, instala num PC dedicado e esquece dele. O perfil de quem instala: sabe formatar um PC, quase sempre tem internet.

### Appliance

**Etapa 8.1 — Imagem Docker de produção.** Ajustar o `Dockerfile` existente: volume para `storage/` e banco, `restart: always`, `force_ssl` desativado para acesso local, healthcheck. Validar num Debian limpo com Docker Compose antes de automatizar.

**Etapa 8.2 — ISO.** Instalação automática (Ubuntu autoinstall ou Debian preseed) com Docker, a imagem do app, o atualizador, restic, avahi (`neajud.local`), NUT e WireGuard. A única pergunta é o disco de instalação, com confirmação. Com internet, baixa a versão mais recente; a ISO completa embute o app para instalações sem conexão. Gerada no CI.

**Etapa 8.3 — Assistente de primeiro acesso.** Em `http://neajud.local`, três opções: novo servidor principal, servidor de backup (fase futura) ou restaurar de backup. Verifica requisitos de hardware e avisa se a máquina é fraca para processar arquivos pesados.

**Etapa 8.4 — Resiliência.**

- Disco criptografado com desbloqueio automático pelo TPM (`systemd-cryptenroll`).
- Guia de BIOS: ligar após queda de energia.
- Nobreak via NUT: desligamento seguro com bateria baixa.
- Watchdog do app e watchdog de hardware.
- Tela local de status no lugar do login do Linux: nome, IP, estado do app e do backup.
- Atualizações de segurança do sistema automáticas, com reinício de madrugada.

**Etapa 8.5 — Discos adicionais.** Detectar disco novo ao ser conectado. Mostrar modelo e tamanho, avisar que será apagado, e oferecer "expandir espaço" ou "espelhar". Nunca juntar discos num único volume sem redundância: cada disco é independente e o app sabe onde está cada versão de arquivo. Discos de backup são identificados por marca própria e nunca aparecem nessa lista.

**Etapa 8.6 — Alertas locais.** Disco enchendo (com previsão de quando lota), SMART indicando falha, nobreak acionado, backup atrasado. Exibidos na interface; enviados à nuvem na Etapa 8.11.

### Backup em disco removível

**Etapa 8.7 — Backup em disco removível.** A primeira versão faz snapshots a cada 2 a 4 horas num disco USB, com perda máxima de algumas horas de trabalho.

**Requisitos:**

- Snapshots com restic (criptografados, incrementais, deduplicados), incluindo banco SQLite e `storage/`. O banco é copiado de forma consistente (backup online do SQLite), nunca copiando o arquivo em uso.
- Retenção dos snapshots: 90 dias. As versões de arquivos nunca são apagadas, porque o próprio app as guarda para sempre.
- Rodízio de dois discos: a interface mostra a data do último backup de cada um e lembra a troca semanal.
- Alerta quando o disco de backup estiver ausente, cheio ou com backup atrasado.
- Restauração pelo assistente de primeiro acesso ("restaurar de backup") numa máquina nova.

**Dimensionamento:** um cliente típico gera menos de 50 GB por mês, cerca de 600 GB por ano. Recomendar disco principal de no mínimo 2 TB e discos de backup do mesmo tamanho ou maiores.

**Critério:** apagar o servidor, instalar a ISO em outra máquina, restaurar do disco e voltar a trabalhar com todos os dados, usuários e versões de arquivos.

### Ligação com a nuvem

**Etapa 8.8 — Pareamento.** O servidor mostra um código; o dono o digita no site ao fazer login; a nuvem devolve um token exclusivo do aparelho. O servidor informa periodicamente seu endereço na rede local, para o site e o launcher listarem os servidores da conta.

**Etapa 8.9 — Licença.** Arquivo de licença assinado com Ed25519, verificado localmente com a chave pública embutida. Regras:

| Situação | Comportamento |
| --- | --- |
| Teste grátis ativo | Tudo liberado |
| Teste expirado, nunca pagou | Somente leitura: consulta e exportação liberadas, sem novos registros |
| Cliente pagante em dia | Tudo liberado |
| Cliente que parou de pagar | Na nuvem: somente leitura por prazo indeterminado; os dados nunca são apagados, e o cliente pode baixar tudo como uma página HTML estática para consultar offline. No servidor local: somente leitura por tempo indeterminado. Consulta e exportação sempre liberadas |
| Comprou a licença definitiva (valor único; exige instalar o servidor local) | Funciona completo, sem recursos de nuvem, preso à versão em que foi comprado. Avança de versão comprando uma atualização ou voltando a assinar |

**Etapa 8.10 — Acesso remoto.** Túnel de saída do servidor até a nuvem; o usuário acessa `neajud.com` e tem a mesma interface do servidor local, com todos os recursos. Requisitos:

- 2FA obrigatório para acesso remoto.
- Arquivos enviados de fora ficam no servidor local; com o servidor offline, vão para uma caixa de entrada temporária e são entregues quando ele reconectar.
- Tentar conexão direta entre navegador e servidor, usando a nuvem como retransmissão só quando necessário.

**Etapa 8.11 — Alertas.** Os alertas locais das Etapas 8.6 e 8.7 são enviados ao dono por e-mail (e futuramente WhatsApp).

**Etapa 8.12 — Atualizador no servidor.** Serviço do sistema, fora do Docker. Fluxo:

1. Consulta a nuvem quando há internet e mostra ao admin o que mudou, em linguagem simples.
2. O admin escolhe "atualizar agora" ou "hoje à noite".
3. Baixa, confere a assinatura, faz backup do banco e do `storage/`.
4. Sobe a nova versão, roda as migrações, verifica se o app respondeu.
5. Se algo falhar, volta sozinho à versão anterior.

**Regras de atualização:**

- O cliente aprova cada atualização, com prazo máximo de adiamento de 30 dias; depois disso o servidor continua funcionando, mas perde os recursos de nuvem.
- Correções críticas de segurança são aplicadas automaticamente, ou bloqueiam o acesso remoto até serem aplicadas.
- Suporte apenas à última versão; a nuvem aceita versões anteriores durante o prazo de adiamento.
- Migrações precisam funcionar em sequência a partir de versões antigas; o CI testa a atualização a partir das últimas versões publicadas.
- Atualização offline pelo mesmo pacote assinado, via pendrive.

**Etapa 8.13 — Migração entre planos.** Exportar uma instância hospedada como backup restaurável na ISO local, e importar um servidor local para a nuvem. Testado no CI.

### Launcher

**Etapa 8.14 — Launcher Tauri.** App nativo com login, lista de servidores, descoberta via mDNS e atualizador próprio assinado (repositório `neajud-launcher`).

## Fase 9 — Rede de produção (compartilhamento entre empresas)

Revista em 20/10/2026 (antes: só compartilhamento de catálogo). O Neajud se espalha pela cadeia de produção: as partes de um mesmo produto são feitas em empresas diferentes, e cada pessoa resolve o que é interno e o que é terceirizado sem sentir que mudou de aplicativo.

**Federação, não banco único.** Cada empresa continua com a sua instância e o seu banco. Atravessa só o que foi compartilhado e o andamento das ordens; preços, estoque e os outros clientes de cada empresa nunca saem dela. Nenhuma instância consulta o banco de outra. Um banco único com todas as empresas foi descartado: um fornecedor atende marcas concorrentes, o servidor local continua possível e cada empresa sai com os seus dados (backup e restauração).

**Caso de referência:**

- A **INPU** (marca) terceiriza na **Novac** (estamparia localizada, usuária do Neajud) e no **Harley** (alta frequência). Há modelos da INPU sem estampa e com frequência: esses só o Harley vê. Se o Harley muda a frequência de uma parte, a Novac pode precisar mudar o desenho.
- A **MKS** (marca) tem modelos com costura programada feitos na **Bordec**; alguns vão só para a Bordec, sem estampa da Novac.
- Hoje a peça volta para a marca entre uma etapa e outra (INPU → Novac → INPU → Harley → INPU). Com o Neajud, passa direto de um fornecedor para o outro (INPU → Novac → Harley → INPU).

**Etapa 9.1 — Uma pessoa, todas as empresas.** Sobre as identidades da Etapa 7.1: um seletor de empresa no cabeçalho (todas rodam o mesmo Neajud, a tela é a mesma) e a **minha mesa**, com as pendências de todas as empresas da pessoa, cada uma com o selo da origem e abrindo no lugar certo. É a caixa de tarefas calculada de `docs/contexto-claude-code.md` ("Pendências viram tarefas"), atravessando empresas.

**Etapa 9.2 — Conta de parceiro.** Gratuita, para quem é convidado para a rede. Uma conta só, com um **papel por item**: **marca** (o molde é dela) ou **fornecedor** (recebeu para produzir). Serve para **receber e acompanhar**; trabalhar dentro do Neajud é assinar. Quem paga é quem tira mais proveito (quem convida), e cada convite pode virar um cliente.

| | Marca gratuita | Fornecedor gratuito | Precisa assinar |
| --- | --- | --- | --- |
| Usuários | Uma pessoa, a convidada | Uma pessoa, a convidada | Criar usuários, funções |
| Moldes | Ver todos os seus; subir o DXF **cru** do seu molde (Etapa 9.3) | Ver e baixar os recebidos | Cadastrar e organizar moldes |
| Arquivos | Anexos do modelo, de qualquer tipo, até um teto | — | Subir versões próprias, ajustar arquivo |
| Versões | — | Recebe o alerta e baixa; quem compartilhou vê "baixou a v4 em 20/10" | Adotar / "não me afeta", versão em uso |
| Roteiro | Define (Etapa 9.10) | — | Define, onde organizou o molde |
| Pedidos | Manda pedidos aos seus fornecedores; confirma o recebimento final | Recebe e vê as ordens; não informa nada (nem status simples) | Baixa por etapas, registrar envio e recebimento |
| Repassar | Compartilha os seus moldes | Não repassa | Ter os próprios fornecedores (Etapa 9.5) |
| O resto | — | — | Clientes próprios, preços, estoque, materiais, relatórios, servidor local |

- O **teto de espaço** da marca gratuita é por marca; o valor se decide com o custo real da nuvem (Fase 3). Acima dele, só assinando.
- **Vídeo e áudio** entram como anexos do modelo: só guardados e tocados no navegador, sem processamento (hoje não são tipos aceitos pelo `FileValidator`).

**Etapa 9.3 — O molde é da marca.** Os moldes vêm da marca, e ela é a dona, mesmo quando outra empresa cadastra: "Slide A · da INPU · cadastrado pela Novac". Cada um é dono do seu trabalho: o molde é da INPU, a arte é da Novac, a frequência é do Harley. Se a INPU deixa de trabalhar com a Novac, o molde continua da INPU e as artes continuam da Novac.

- **Quem cadastra:** a marca (gratuita ou não) ou um fornecedor que assina, em nome dela. Quem tem o DXF cadastra; o Slide B, só com frequência, pode nascer no Harley.
- **Cru e organizado:** a marca gratuita sobe o DXF como o recebeu (**cru**); o fornecedor que assina **organiza** (partes, tamanhos, grade) ao receber. A marca vê no painel o estado de cada molde.
- **Anexos do modelo:** o material de referência que hoje vai pelo WhatsApp (CDR, PSD, fotos, vídeos, áudios) acompanha o molde para os fornecedores consultarem; não são a arte de produção.
- **Painel da marca:** os seus moldes, quem os cadastrou, com quem estão compartilhados, e os pedidos. A marca compartilha ela mesma (a INPU manda o Slide B direto ao Harley).
- No servidor de quem cadastra, a marca é um `Client` ligado à empresa dela na nuvem; os moldes desse cliente são os que aparecem no painel da marca.

**Etapa 9.4 — Catálogo compartilhado.** Moldes públicos ou compartilhados são publicados na nuvem; os servidores guardam os retratos das versões que usam, para trabalhar offline. Rascunhos criados offline são publicados quando houver conexão.

**Níveis de partida:**

| Nível | Exemplo | O que vai por padrão |
| --- | --- | --- |
| Produto | Tênis | Todos os modelos, moldes, partes e cortes do produto |
| Modelo | Tenis [TNS] | Os moldes 001-TNS, 002-TNS e 003-TNS, com partes e cortes |
| Molde | 002-TNS Furado | O molde e suas partes (herdadas e próprias) |
| Parte | Lateral do 002-TNS | Todos os cortes da lateral |
| Corte | Lateral do 002-TNS, corte 29-30 | Só aquele corte, o nível mais granular |

Referências e nomes agrupam artes; quando artes são marcadas para compartilhar, vão com a sua referência e nome.

**Etapa 9.5 — Compartilhamento como objeto próprio.** Registra quem compartilhou, com qual empresa, o ponto de partida, as exclusões, as artes marcadas, a permissão (baixar e produzir) e a política de itens futuros. Nunca altera a visibilidade dos itens de origem. Compartilha quem criou o item, a marca dona do molde (mesmo cadastrado por outro) e quem o cadastrou em nome dela. **Repassar** o que recebeu (o Harley manda parte do serviço para a "Frequência Sul") exige assinar: quem recebe vira fornecedor de quem repassou, e o repasse fica dentro da etapa dele, sem mudar o roteiro da marca.

**Etapa 9.6 — Árvore de seleção.**

- Ao escolher o ponto de partida, estrutura e cortes abaixo dele vêm marcados; qualquer item pode ser desmarcado.
- Artes são itens da árvore, sob o corte a que pertencem, e começam desmarcadas. Marcar uma arte ligada à estampa de um cliente mostra um aviso com o nome do cliente.
- Itens criados depois: quem compartilha escolhe se entram automaticamente, com uma opção para estrutura e cortes e outra para artes. Um item novo dentro de algo desmarcado continua fora.
- Antes de confirmar, uma pré-visualização mostra o total que será enviado (ex: 2 moldes, 6 partes, 66 cortes, 12 artes).
- Quem recebe vê o caminho até o item como contexto (Tênis › Tenis › 002-TNS › Lateral), mas não os itens vizinhos.

**Etapa 9.7 — Entrega pela nuvem.** A origem publica o item; o servidor de quem recebe baixa uma cópia para produzir offline. Na biblioteca, aparece como "recebido de Empresa X", ligado à parte do catálogo pelo UUID. Quem assina pode subir versões próprias dele (Etapa 9.8); no gratuito, é somente leitura.

**Etapa 9.8 — Versões entre empresas.** Substitui a escolha "presa à versão / acompanhando" (antiga 9.5).

- Qualquer participante que assina sobe uma versão nova de um item, recebido ou criado por ele (o Harley ajusta o DXF da Lateral para a máquina de frequência). Nada é sobrescrito: a versão entra no histórico com o autor ("v4 · Harley · 20/10"), e **cada empresa tem a sua versão em uso**.
- O alerta "arquivo modificado" vai **só para quem compartilhou** com o autor da mudança (o Harley muda, a Novac é avisada; se a INPU tivesse compartilhado direto com o Harley, seria a INPU).
- Quem recebe o alerta decide: **adotar** (o que depende do arquivo fica marcado "anterior à versão em uso", como o "anterior ao piloto atual" de hoje) ou **não me afeta**, com quem decidiu e quando.
- **Cascata:** adotando, a versão de quem adotou mudou, e quem recebeu dele ganha o alerta (a Novac adota a v4 do Harley → a Bordec, que recebeu da Novac, decide também). Com "não me afeta", a corrente para ali.
- **Sem aviso de divergência** entre fornecedores em versões diferentes (decidido: é ruído; "não me afeta" pode ser verdade).
- O caso da frequência é este mesmo fluxo, sem declarar dependências: o Harley sobe a frequência nova, a Novac é avisada e decide se redesenha. **Por agora a frequência é um anexo** (PDF, CDR ou foto) que a Novac baixa e abre. **Evolução:** a frequência sobreposta ao desenho da Novac na página da arte (v3 × v4): PDF primeiro (tem escala), depois a foto com alinhamento manual (arrastar, girar, escalar, transparência), depois por pontos, e por fim com os marcadores do calibrador de cor (`docs/cor-lisa/calibrador-de-cor.md`). CDR depende da ferramenta de conversão (Decisões em aberto).

**Etapa 9.9 — Revogação e rastreio.** Revogar bloqueia novos downloads e atualizações e marca o item como revogado no destino. Cópias já baixadas não podem ser apagadas remotamente, e a interface diz isso antes de compartilhar. Todo download fica registrado, e quem compartilhou vê quem baixou cada versão. A marca vê no painel **por onde o molde passou** (INPU → Novac → Harley → Frequência Sul), só como rastreio, sem controle.

**Etapa 9.10 — Roteiro.** Quem faz cada etapa de uma parte, e em que ordem (Lateral do Slide A: estampa → Novac, depois frequência → Harley). É a sequência física: o segundo fornecedor espera o primeiro entregar.

- **Granular, herdando de cima:** marca → molde → variação (a herança da Fase 5) → parte → pedido → parte no pedido. Cada nível mostra de onde veio o valor ("herdado da INPU") e muda só ali; mudar um nível vale para os de baixo que não mudaram. Ex: a INPU diz "estampa → Novac, frequência → Harley"; o Slide B muda para "só frequência → Harley"; a Palmilha do Slide A, "sem estampa".
- **Fornecedor e ordem herdam separados:** um molde mantém a ordem da marca e troca só quem faz uma etapa.
- **Quem define:** a marca, em qualquer nível (definir roteiro é configuração, vale no gratuito); o fornecedor que organizou o molde, no molde, na variação e na parte; quem manda o pedido, no pedido. **Em conflito, a última mudança vale**, e o outro recebe o alerta "roteiro alterado por …".

**Etapa 9.11 — Pedido na rede.**

- **A marca manda o pedido** aos seus fornecedores, de graça: a ordem nasce na marca e se divide pelo roteiro, uma ordem por fornecedor, cada uma no Neajud dele como pedido normal. A marca acompanha no painel.
- **Quando a marca pede por fora** (WhatsApp, o caso mais comum no começo), o fornecedor que assina lança no Neajud dele e o pedido **entra na rede** como pedido da marca, registrado "lançado pela Novac em nome da INPU".
- **A marca contrata cada fornecedor.** A Novac só **encaminha** a ordem ao Harley: não há preço entre os dois, e cada um acerta o seu com a marca sem o outro ver.
- **Passagens:** quem assina registra o envio ("enviado para o Harley, 500 pares") e as etapas; a marca gratuita confirma o **recebimento final** ("recebido, 500 pares"). O meio com um fornecedor gratuito aparece como "em andamento no Harley"; informar o andamento é motivo para ele assinar.

**Regra de isolamento:** quem recebe nunca vê a estampa, os outros clientes nem os preços de quem compartilhou, nem itens que não foram marcados.

## Fora do escopo agora

Estes itens não devem ser implementados nas fases acima, mas o desenho não pode fechar a porta para eles.

| Item | Resumo | Depende de |
| --- | --- | --- |
| Nó de backup | Segundo PC (na empresa ou na casa do dono) como réplica com histórico, via WireGuard; promoção a principal com controle de mandato para evitar dois principais | Fase 8 |
| Backup na nuvem | Snapshots restic criptografados no próprio servidor, enviados a armazenamento S3 (ex: Backblaze B2), cobrados por volume | Fase 8 |
| Propostas de versão | Outra empresa propõe nova versão de uma parte; o autor aceita como oficial ou ela vira variante (entre empresas da rede, já resolvido de outro jeito: cada uma sobe a sua e quem compartilhou adota, Etapa 9.8) | Fase 5 |
| Classificação de mudança | Versões marcadas como compatíveis (alerta simples) ou incompatíveis (revisão obrigatória) | Fase 5 |
| Script de instalação | Instalação em Linux ou TrueNAS já existentes, sem a ISO | Fase 8 |
| Aviso de cor parecida | Ao subir uma cor lisa quase igual a uma existente, avisar ("parece a Amarelo v36") antes de criar outra versão | Etapa 2.7 |
| Offline no navegador | Descartado: o servidor local cobre esse caso | — |

## Decisões em aberto

- [ ] Moldes sem cliente (base da própria empresa) para compartilhar entre empresas na Fase 9, já que hoje todo molde pertence a um cliente. (Na rede, o molde de uma marca já é do `Client` ligado a ela, Etapa 9.3; falta o molde que é da própria empresa.)
- [ ] Na nuvem, uma instância por empresa (Etapa 3.1, um container cada) ou um processo só com um SQLite por empresa (mesmo isolamento e formato de backup, menos memória; jobs, cabo e cache com a empresa no contexto, migrações em todos os bancos, todas atualizam juntas). Discutido em 20/10/2026, sem decisão.
- [ ] Ligação entre o Nome da arte (ex: "Bluey Azul") e a Estampa da Fase 6: o nome pode virar o vínculo com a estampa de origem.
- [ ] Idioma deste documento no repositório: o AGENTS.md é só em inglês; este documento já está em `docs/` em português (26/09/2026) — traduzir?
- [ ] Valor da mensalidade, duração do teste grátis e gateway de cobrança (Pix e boleto recorrentes).
- [ ] Ferramenta de conversão para CDR, e se o formato entra na primeira versão.
- [ ] Requisitos mínimos de hardware do servidor principal (CPU, memória, disco).
- [ ] Texto de privacidade e termos para a LGPD, com revisão jurídica: usuários na nuvem e dados de clientes finais.
