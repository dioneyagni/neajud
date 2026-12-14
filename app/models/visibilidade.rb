# Who sees which records (Etapa 2.8, decided 10/10/2026): everyone uses the
# same screens, and this is the single place that says, per model, which rows
# a person may see — the empresa's team sees everything; a "cliente final"
# (a vínculo tied to a Client) sees only what is that client's. The Funções
# grid (Autorizacao) says what a person may *do*; this says *whose* records.
#
# Between empresas nothing is filtered here: each empresa is its own instance
# (docs/plano.md Fase 3). On top of these rules, a kind the client's grid
# closes (TiposParaCliente, 2.8 3a) hides its records entirely.
#
# A model without a rule raises: a new model must say who sees it.
#
# Usage: Visibilidade.new(Current.user&.cliente).escopo(Pedido) # => Pedido.where(client: …) or Pedido.all
class Visibilidade
  # The client's own rows, by the path from each model to its client.
  DO_CLIENTE = {
    "Client" => ->(c) { Client.where(id: c.id) },
    "Pedido" => ->(c) { Pedido.where(client_id: c.id) },
    "Molde" => ->(c) { Molde.where(client_id: c.id) },
    "MovimentoEstoque" => ->(c) { MovimentoEstoque.where(client_id: c.id) },
    # Artes are the client's; a corte is when linked to one of its moldes.
    "Arquivo" => ->(c) { Arquivo.where(client_id: c.id).or(Arquivo.where(id: ArquivoMolde.where(molde_id: Molde.where(client_id: c.id)).select(:arquivo_id))) },
    "Arte" => ->(c) { Arte.where(id: Arquivo.where(client_id: c.id).select(:arte_id)) },
    "Referencia" => ->(c) { Referencia.where(molde_id: Molde.where(client_id: c.id)) },
    "Tamanho" => ->(c) { Tamanho.where(arquivo_id: DO_CLIENTE["Arquivo"].call(c).select(:id)) },
    "ArquivoVersion" => ->(c) { ArquivoVersion.where(arquivo_id: DO_CLIENTE["Arquivo"].call(c).select(:id)) },
    "ItemPedido" => ->(c) { ItemPedido.where(pedido_id: Pedido.where(client_id: c.id)) },
    "BaixaProducao" => ->(c) { BaixaProducao.where(pedido_id: Pedido.where(client_id: c.id)) },
    "AprovacaoArte" => ->(c) { AprovacaoArte.where(arte_id: DO_CLIENTE["Arte"].call(c).select(:id)) },
    "SolicitacaoAprovacao" => ->(c) { SolicitacaoAprovacao.where(arte_id: DO_CLIENTE["Arte"].call(c).select(:id)) },
    "AlteracaoArte" => ->(c) { AlteracaoArte.where(arte_id: DO_CLIENTE["Arte"].call(c).select(:id)) },
    "FaixaDePreco" => ->(c) { FaixaDePreco.where(molde_id: Molde.where(client_id: c.id)) },
    # Dublagem 4/5: he picks his item's construção among the empresa's and
    # his own; the layers stay the team's (they show the ligantes).
    "Construcao" => ->(c) { Construcao.do_cliente_ou_da_empresa(c) }
  }.freeze
  # The coleção geral (Etapa 2.5a, decided 12/10/2026): works "no catálogo"
  # open to every client — to read only. Writes never see them (escopo's
  # colecao_geral: false, the default), so no client edits another's work.
  COLECAO_GERAL = {
    "Arte" => -> { Arte.da_colecao_geral },
    "Arquivo" => -> { Arquivo.where(arte_id: Arte.da_colecao_geral.select(:id)) },
    "ArquivoVersion" => -> { ArquivoVersion.where(arquivo_id: Arquivo.where(arte_id: Arte.da_colecao_geral.select(:id)).select(:id)) }
  }.freeze
  # The same for everyone: the official catalog and the empresa's lists.
  COMUNS = %w[Produto Modelo Peca MateriaPrima GrupoMaterial CorMaterial].freeze
  # The team's own business: a cliente final sees none of it.
  # Dublagem 3/5: a construção's layers show the ligantes, the factory's only.
  # Dublagem 5a: the ordens de dublagem are the factory's (a cliente final
  # sees "Aguardando: dublagem" on his pedido).
  # Rede editável 1/2: the dublagem network (the ligante is the factory's);
  # 2/2a: its histórico.
  # Painel 2/4a: the factory's turnos, calendar and rhythms.
  # Painel 3/4a–b: the programação — its moves, photos and viradas.
  DA_EQUIPE = %w[User Funcao Vinculo ExclusaoLog Empresa CamadaConstrucao OrdemDublagem LigacaoDublagem LiganteDaLigacao SituacaoDublagem AlteracaoDaRede Turno ExcecaoCalendario RitmoProducao Maquina TrabalhoDaMaquina AlteracaoDaMaquina MovimentoDaFila FotoDaFila RecorteDaMontagem VezDaFoto ViradaDoPedido PlanoDaEtapa ResponsavelDePendencia].freeze

  # The kind that hides a model's rows when closed (TiposParaCliente).
  TIPO_DO_MODELO = {
    "Pedido" => "pedidos", "ItemPedido" => "pedidos", "BaixaProducao" => "pedidos",
    "Molde" => "moldes", "Referencia" => "moldes",
    "MovimentoEstoque" => "estoque",
    "Tamanho" => "cortes",
    "FaixaDePreco" => "valores"
  }.freeze
  # With the cortes closed, the files are the artes only.
  SO_ARTES = {
    "Arquivo" => ->(escopo) { escopo.where("arquivos.category IS NULL OR arquivos.category <> 'corte'") },
    "ArquivoVersion" => ->(escopo) { escopo.where.not(arquivo_id: Arquivo.where(category: "corte").select(:id)) }
  }.freeze

  # Primeiros passos 3/6: sample data. These models carry `exemplo`; an Arte
  # is sample when one of its arquivos is; a pedido's children follow it.
  COM_EXEMPLO = %w[Client Molde Arquivo Pedido Construcao].freeze
  EXEMPLO_DO_PEDIDO = %w[ItemPedido BaixaProducao].freeze

  # abertos: the client's open kinds; read from its grid when not given.
  # mostra_exemplo: the person's choice; a cliente final never sees sample data.
  def initialize(cliente, abertos: nil, mostra_exemplo: true)
    @cliente = cliente
    @mostra_exemplo = mostra_exemplo && cliente.nil?
    @abertos = abertos || (cliente && TiposParaCliente.abertos_para(cliente))
  end

  # colecao_geral: true adds the coleção geral — for reading (GET pages, live
  # updates); writes leave it out.
  # Usage: visibilidade.escopo(Molde).ativos.order(:nome)
  #        visibilidade.escopo(Arquivo, colecao_geral: true)
  def escopo(modelo, colecao_geral: false)
    sem_exemplo(modelo, escopo_sem_filtro_de_exemplo(modelo, colecao_geral))
  end

  def cliente?
    !@cliente.nil?
  end

  # The team sees every kind. Usage: visibilidade.aberto?(:original)
  def aberto?(tipo)
    tipo = tipo.to_s
    raise ArgumentError, "unknown kind #{tipo.inspect}; expected one of #{TiposParaCliente::TIPOS.join(", ")}" unless TiposParaCliente::TIPOS.include?(tipo)

    @cliente.nil? || @abertos.include?(tipo)
  end

  private

  def escopo_sem_filtro_de_exemplo(modelo, colecao_geral)
    nome = modelo.name
    regra = DO_CLIENTE[nome]
    raise ArgumentError, "#{nome} has no visibility rule; expected one of #{(DO_CLIENTE.keys + COMUNS + DA_EQUIPE).sort.join(", ")}" unless regra || COMUNS.include?(nome) || DA_EQUIPE.include?(nome)
    return modelo.all if @cliente.nil? || COMUNS.include?(nome)
    return modelo.none if DA_EQUIPE.include?(nome) || fechado_por_tipo?(nome)

    escopo = regra.call(@cliente)
    escopo = escopo.or(COLECAO_GERAL[nome].call) if colecao_geral && COLECAO_GERAL.key?(nome)
    aberto?("cortes") ? escopo : SO_ARTES.fetch(nome, :itself.to_proc).call(escopo)
  end

  # Hides the sample rows unless this person chose to see them.
  def sem_exemplo(modelo, escopo)
    return escopo if @mostra_exemplo

    nome = modelo.name
    return escopo.where(exemplo: false) if COM_EXEMPLO.include?(nome)
    return escopo.where.not(pedido_id: Pedido.where(exemplo: true).select(:id)) if EXEMPLO_DO_PEDIDO.include?(nome)
    return escopo.where.not(id: Arquivo.where(exemplo: true).where.not(arte_id: nil).select(:arte_id)) if nome == "Arte"

    escopo
  end

  def fechado_por_tipo?(nome)
    tipo = TIPO_DO_MODELO[nome]
    !tipo.nil? && !aberto?(tipo)
  end
end
