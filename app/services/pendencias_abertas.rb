# Everything that is pending across the pedidos not yet confirmed, grouped by
# pedido and sorted into an área (Etapa 2.13, 1/3). Read only: nothing is
# stored — a pendência is computed from the files and closes by itself when
# they resolve (decided 26/09/2026). It reuses PedidoBloqueiosService, so a
# new bloqueio type must be placed in an área here (AREAS), or the page
# raises with the type's name instead of hiding it.
#
# Usage: PendenciasAbertas.call(visiveis(Pedido).ativos).total # => 23
#        PendenciasAbertas.call(pedidos, area: :preco).grupos.map { |g| g.pedido.uuid }
class PendenciasAbertas
  AREAS = {
    preco: %i[sem_preco sem_preco_dtf sem_preco_impressao sem_preco_dublado sem_preco_tecido],
    arquivo: %i[arquivo_excluido sem_corte sem_lado sem_arquivo tamanho_sem_arquivo sem_medida nao_cabe nao_cabe_em_pe nao_cabe_girada],
    cliente: %i[pedido_sem_cliente arte_sem_cliente arte_de_outro_cliente],
    quantidade: %i[zerado abaixo_do_minimo],
    material: %i[sem_material construcao_nao_serve sem_largura]
  }.freeze
  ROTULOS = { preco: "Preço", arquivo: "Arquivo e corte", cliente: "Cliente", quantidade: "Quantidade", material: "Material" }.freeze

  Pendencia = Struct.new(:area, :bloqueio, keyword_init: true)
  Grupo = Struct.new(:pedido, :pendencias, keyword_init: true)

  def self.call(pedidos, area: nil)
    new(pedidos, area).call
  end

  def self.area_do(tipo)
    AREAS.each { |area, tipos| return area if tipos.include?(tipo) }
    raise ArgumentError, "bloqueio type #{tipo.inspect} has no área; expected one of #{AREAS.values.flatten.join(", ")}"
  end

  def initialize(pedidos, area)
    @pedidos = pedidos
    @area = area&.to_sym
  end

  # The oldest pedido first; a pedido with nothing in the área is left out.
  def call
    todos = @pedidos.nao_confirmados.includes(:client).order(:created_at, :id).filter_map { |pedido| grupo_de(pedido) }
    Resultado.new(todos, @area)
  end

  private

  def grupo_de(pedido)
    pendencias = pedido.bloqueios_confirmacao.map { |b| Pendencia.new(area: self.class.area_do(b.tipo), bloqueio: b) }
    Grupo.new(pedido: pedido, pendencias: pendencias) if pendencias.any?
  end

  # The groups of one área (or all), with the counts of every área for the filter.
  class Resultado
    def initialize(grupos, area)
      @todos = grupos
      @area = area
    end

    def grupos
      return @todos unless @area

      @todos.filter_map { |g| filtrado(g) }
    end

    def total = @todos.sum { |g| g.pendencias.size }

    def pedidos_com_pendencia = @todos.size

    # Usage: resultado.contagem(:preco) # => 6
    def contagem(area) = @todos.sum { |g| g.pendencias.count { |p| p.area == area } }

    private

    def filtrado(grupo)
      pendencias = grupo.pendencias.select { |p| p.area == @area }
      Grupo.new(pedido: grupo.pedido, pendencias: pendencias) if pendencias.any?
    end
  end
end
