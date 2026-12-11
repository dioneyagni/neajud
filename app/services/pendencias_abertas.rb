# Everything that is pending across the pedidos not yet confirmed, grouped by
# pedido and sorted into an área (Etapa 2.13, 1/3). Read only: nothing is
# stored — a pendência is computed from the files and closes by itself when
# they resolve (decided 26/09/2026). It reuses PedidoBloqueiosService, so a
# new bloqueio type must be placed in an área here (AREAS), or the page
# raises with the type's name instead of hiding it.
#
# Usage: PendenciasAbertas.call(visiveis(Pedido).ativos).total # => 23
#        PendenciasAbertas.call(pedidos, area: :preco).grupos.map { |g| g.pedido.uuid }
#        PendenciasAbertas.call(pedidos, quem: quem, ver: :minhas) # only the signed-in person's (2/3)
class PendenciasAbertas
  AREAS = {
    preco: %i[sem_preco sem_preco_dtf sem_preco_impressao sem_preco_dublado sem_preco_tecido],
    arquivo: %i[arquivo_excluido sem_corte sem_lado sem_arquivo tamanho_sem_arquivo sem_medida nao_cabe nao_cabe_em_pe nao_cabe_girada],
    cliente: %i[pedido_sem_cliente arte_sem_cliente arte_de_outro_cliente],
    quantidade: %i[zerado abaixo_do_minimo],
    material: %i[sem_material construcao_nao_serve sem_largura],
    # No bloqueio of a pedido: the photos of a received montagem (FotosPendentes, 2.14 3/3a).
    arquivo_recebido: []
  }.freeze
  ROTULOS = { preco: "Preço", arquivo: "Arquivo e corte", cliente: "Cliente", quantidade: "Quantidade", material: "Material", arquivo_recebido: "Arquivo recebido" }.freeze

  VISOES = %i[minhas sem_responsavel].freeze

  # responsavel: the label (QuemRespondePelaPendencia); minha: it is the viewer's.
  Pendencia = Struct.new(:area, :bloqueio, :responsavel, :minha, :sem_responsavel, keyword_init: true)
  Grupo = Struct.new(:pedido, :pendencias, keyword_init: true)

  def self.call(pedidos, area: nil, quem: nil, ver: nil)
    new(pedidos, area, quem, ver&.to_sym).call
  end

  def self.area_do(tipo)
    AREAS.each { |area, tipos| return area if tipos.include?(tipo) }
    raise ArgumentError, "bloqueio type #{tipo.inspect} has no área; expected one of #{AREAS.values.flatten.join(", ")}"
  end

  def initialize(pedidos, area, quem, ver)
    @pedidos = pedidos
    @area = area&.to_sym
    @quem = quem
    @ver = ver
  end

  # The oldest pedido first; a pedido with nothing in the área is left out.
  def call
    todos = @pedidos.nao_confirmados.includes(:client).order(:created_at, :id).filter_map { |pedido| grupo_de(pedido) }
    Resultado.new(todos, @area, @ver)
  end

  private

  def grupo_de(pedido)
    pendencias = pedido.bloqueios_confirmacao.map { |b| pendencia_de(b) }
    Grupo.new(pedido: pedido, pendencias: pendencias) if pendencias.any?
  end

  def pendencia_de(bloqueio)
    area = self.class.area_do(bloqueio.tipo)
    return Pendencia.new(area: area, bloqueio: bloqueio, minha: false, sem_responsavel: false) unless @quem

    Pendencia.new(area: area, bloqueio: bloqueio, responsavel: @quem.rotulo(area), minha: @quem.minha?(area), sem_responsavel: !@quem.responsavel?(area))
  end

  # The groups of one área (or all), with the counts of every área for the filter.
  class Resultado
    def initialize(grupos, area, ver)
      @todos = grupos
      @area = area
      @ver = ver
    end

    def grupos
      return @todos unless @area || @ver

      @todos.filter_map { |g| filtrado(g) }
    end

    # The same pendências under another filter, without walking the pedidos again (3/3).
    # Usage: resultado.filtrado_por(area: :preco, ver: :minhas)
    def filtrado_por(area: nil, ver: nil) = self.class.new(@todos, area&.to_sym, ver&.to_sym)

    def total = @todos.sum { |g| g.pendencias.size }

    def pedidos_com_pendencia = @todos.size

    # Usage: resultado.contagem(:preco) # => 6
    # Usage: resultado.contagem(:preco, :minhas) # => 3, only the person's own
    def contagem(area, visao = nil) = @todos.sum { |g| g.pendencias.count { |p| p.area == area && (visao.nil? || da_visao?(p, visao)) } }

    # Pedidos with at least one pendência of the visão.
    def pedidos_de(visao) = @todos.count { |g| g.pendencias.any? { |p| da_visao?(p, visao) } }

    # Usage: resultado.contagem_de(:minhas) # => 14
    def contagem_de(visao) = @todos.sum { |g| g.pendencias.count { |p| da_visao?(p, visao) } }

    private

    def filtrado(grupo)
      pendencias = grupo.pendencias.select { |p| (@area.nil? || p.area == @area) && (@ver.nil? || da_visao?(p, @ver)) }
      Grupo.new(pedido: grupo.pedido, pendencias: pendencias) if pendencias.any?
    end

    def da_visao?(pendencia, visao)
      visao == :minhas ? pendencia.minha : pendencia.sem_responsavel
    end
  end
end
