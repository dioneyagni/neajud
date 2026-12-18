# The header's menu (reestilização PR 1b, decided 18/12/2026): six groups —
# Hoje, Artes, Pedidos, Cadastros, Materiais, Administração — each with only
# the pages this person's função may open. One source for the desktop's
# dropdowns, the phone's panel and the dock (DockPorFuncao).
#
# `contexto` answers what the controller helpers answer (pode?, pode_acao?,
# dono?, cliente_final?, aberto_ao_cliente?); `producao` is OQueProduzimos.
# Passing them in keeps this testable with a plain fake.
#
# Usage: MenuPrincipal.new(contexto: self, producao: OQueProduzimos.atual).grupos
#        # => [#<Grupo chave: "hoje", itens: [#<Item chave: "painel", …>]>, …]
class MenuPrincipal
  Item = Struct.new(:chave, :rotulo, :caminho, keyword_init: true)
  Grupo = Struct.new(:chave, :rotulo, :itens, keyword_init: true)

  ROTAS = Rails.application.routes.url_helpers

  def initialize(contexto:, producao:)
    @contexto = contexto
    @producao = producao
  end

  # Groups with at least one item.
  def grupos
    montagem.filter_map do |chave, rotulo, itens|
      itens = itens.compact
      Grupo.new(chave: chave, rotulo: rotulo, itens: itens) if itens.any?
    end
  end

  # Every item of every group, by chave. Usage: menu.item("galeria")
  def item(chave)
    grupos.flat_map(&:itens).find { |item| item.chave == chave.to_s }
  end

  private

  attr_reader :contexto, :producao

  def montagem
    [ [ "hoje", "Hoje", hoje ], [ "artes", "Artes", artes ], [ "pedidos", "Pedidos", pedidos ],
     [ "cadastros", "Cadastros", cadastros ], [ "materiais", "Materiais", materiais ],
     [ "administracao", "Administração", administracao ] ]
  end

  def hoje
    return [] unless contexto.pode?(:pedidos, :ver)

    painel = contexto.aberto_ao_cliente?(:pedidos)
    [ (novo("painel", "Painel", ROTAS.painel_path) if painel),
     (novo("pendencias", "Pendências", ROTAS.pendencias_path) unless contexto.cliente_final?),
     (novo("linha_do_tempo", "Linha do tempo", ROTAS.painel_path(visao: "tempo")) if painel) ]
  end

  def artes
    [ novo("galeria", "Galeria", ROTAS.root_path),
     (novo("cores", "Cores", ROTAS.cores_path) if contexto.pode?(:artes, :ver) && producao.produz?("cor_lisa")) ]
  end

  def pedidos
    return [] unless contexto.pode?(:pedidos, :ver) && contexto.aberto_ao_cliente?(:pedidos)

    [ novo("pedidos", "Pedidos", ROTAS.pedidos_path),
     (novo("tecido", "Pedidos de tecido", ROTAS.pedidos_tecido_path) if producao.tecido?),
     (novo("dublagens", "Dublagens", ROTAS.dublagens_path) if equipe_de_estoque?) ]
  end

  def cadastros
    [ (novo("clientes", "Clientes", ROTAS.clients_path) if contexto.pode?(:clientes, :ver)) ] + catalogo
  end

  def catalogo
    return [] unless contexto.pode?(:catalogo, :ver) && producao.produz?("calcado")

    [ novo("modelos", "Modelos", ROTAS.modelos_path), novo("pecas", "Peças", ROTAS.pecas_path),
     (novo("moldes", "Moldes", ROTAS.moldes_path) if contexto.aberto_ao_cliente?(:moldes)) ]
  end

  def materiais
    return [] unless contexto.pode?(:estoque, :ver) && contexto.aberto_ao_cliente?(:estoque)

    [ novo("materiais", "Materiais", ROTAS.materiais_path), novo("movimentos", "Movimentos", ROTAS.movimentos_path) ] + da_equipe_de_estoque
  end

  def da_equipe_de_estoque
    return [] unless equipe_de_estoque?

    [ novo("grupos", "Grupos de material", ROTAS.grupo_materiais_path), novo("construcoes", "Construções", ROTAS.construcoes_path),
     novo("rede", "Rede de dublagens", ROTAS.rede_de_dublagens_path) ]
  end

  def administracao
    [ (novo("lixeira", "Lixeira", ROTAS.lixeira_path) if contexto.pode?(:lixeira, :ver)),
     (novo("usuarios", "Usuários", ROTAS.usuarios_path) if contexto.pode_acao?(:gerenciar_usuarios)) ] + do_dono
  end

  def do_dono
    return [] unless contexto.dono?

    [ novo("funcoes", "Funções", ROTAS.funcoes_path), novo("visibilidade", "Visibilidade", ROTAS.edit_visibilidade_path),
     novo("parametros", "Parâmetros", ROTAS.edit_parametros_path), novo("turnos", "Turnos", ROTAS.parametros_turnos_path),
     novo("maquinas", "Máquinas", ROTAS.parametros_maquinas_path) ]
  end

  def novo(chave, rotulo, caminho)
    Item.new(chave: chave, rotulo: rotulo, caminho: caminho)
  end

  def equipe_de_estoque?
    !contexto.cliente_final? && contexto.pode?(:estoque, :ver)
  end
end
