# The sample data of a tecido factory (Primeiros passos 4/6b, decided
# 02/12/2026; "enxuto"): the wizard's Oxford and paper, a corrida and a cor
# lisa (real upload and processing) and four pedidos with both, one per
# stage of the cycle — rascunho, confirmado, em produção (Impressão done) and
# entregue. The fabric is the client's own and its stock comes in with the
# sample, so no baixa waits for material. Through the app's own services, and
# marked `exemplo`.
#
# Usage: ExemploTecido.new(client: cliente, amostras: AmostrasDoExemplo.new, autoria: { changed_by: "exemplo" }).criar!
class ExemploTecido
  include ConstrutorDeExemplo

  OBRAS = { "corrida" => { metros: 12.5, lado_mm: 300 }, "cor_lisa" => { metros: 3, lado_mm: 200 } }.freeze
  PRECO_DA_IMPRESSAO = 12

  def initialize(client:, amostras:, autoria:)
    @client = client
    @amostras = amostras
    @autoria = autoria
  end

  def criar!
    @client.update!(preco_impressao_metro_tecido: PRECO_DA_IMPRESSAO)
    tecido, papel = cadastrar_materiais(%w[oxford_branco papel])
    estocar(tecido, client: @client)
    estocar(papel)
    artes = OBRAS.keys.each_with_index.map { |tipo, indice| criar_obra(tipo, indice, tecido) }
    %w[rascunho confirmado em_producao entregue].map { |estado| pedido_em(estado, artes, tecido) }
  end

  private

  def criar_obra(tipo, indice, tecido)
    arte = Arte.novo_do_tipo(tipo).tap { |nova| nova.materia_prima = tecido }.tap(&:save!)
    @amostras.amostra(indice, OBRAS.fetch(tipo)[:lado_mm]) do |upload|
      subir_e_processar(arte.arquivos.build(client: @client, nome: "#{tipo == 'corrida' ? 'Estampa corrida' : 'Cor lisa'} de exemplo", exemplo: true), upload)
    end
    arte.reload
  end

  def pedido_em(estado, artes, tecido)
    pedido = Pedido.create!(client: @client, tipo: "tecido", exemplo: true, dono_tecido: "cliente")
    artes.each { |arte| pedido.itens_pedido.create!(arquivo: arte.arquivos.first, materia_prima: tecido, metros: metros_da_obra(arte.tipo)) }
    return pedido if estado == "rascunho"

    bloqueios = PedidoBloqueiosTecido.call(pedido)
    raise "sample pedido #{pedido.uuid} can't be confirmed: #{bloqueios.map(&:descricao).to_sentence}" if bloqueios.any?

    ConfirmarPedidoSemCorte.call(pedido)
    avancar(pedido.reload, estado)
  end

  def avancar(pedido, estado)
    return pedido if estado == "confirmado"

    baixar(pedido, "impressao", metros_do_pedido(pedido))
    return pedido.reload if estado == "em_producao"

    baixar(pedido, "calandra", metros_do_pedido(pedido))
    EntregarPedidoService.call(pedido.reload, confirmar: true, user: @autoria[:user])
    pedido.reload
  end

  # E2E of 4/6b: the shared database has a 10 m minimum.
  def metros_da_obra(tipo)
    metros_com_minimo(OBRAS.fetch(tipo)[:metros])
  end
end
