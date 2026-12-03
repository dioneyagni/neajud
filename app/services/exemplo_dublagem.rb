# The sample data of a dublagem factory (Primeiros passos 4/6d, decided
# 02/12/2026; "enxuto"): a construção Oxford over Lona with a 35 µm filme
# (dubbed before the estampa, so its dublado goes through the stock), an
# ordem de dublagem done for it, and four tecido pedidos printed on the
# dublado — rascunho, confirmado, em produção (Impressão done) and entregue.
# The network, the materials, the ordem and the pedidos all go through the
# app's own services; all marked `exemplo`.
#
# Usage: ExemploDublagem.new(client: cliente, amostras: AmostrasDoExemplo.new, autoria: { changed_by: "exemplo" }).criar!
class ExemploDublagem
  include ConstrutorDeExemplo

  METROS_DO_PEDIDO = 12.5
  PRECO_FINAL = 46
  PRECO_DA_IMPRESSAO = 12
  # More than the three confirmed pedidos take, so none waits for the dublado.
  METROS_DA_ORDEM = 50
  FILME_DE_35_MICRAS = { grupo: "Filme", cor: "Branco", largura: "1.40 m", micras: 35, tipo: "filme" }.freeze

  def initialize(client:, amostras:, autoria:)
    @client = client
    @amostras = amostras
    @autoria = autoria
  end

  def criar!
    @client.update!(preco_impressao_metro_tecido: PRECO_DA_IMPRESSAO)
    ImportarRedeDeDublagens.new.call
    construcao = criar_construcao
    fazer_a_ordem(construcao)
    arquivo = criar_obra(construcao)
    %w[rascunho confirmado em_producao entregue].map { |estado| pedido_em(estado, arquivo, construcao) }
  end

  private

  # A construção's name stays unique across the trash: after the sample was
  # erased, the old one comes back instead of a second one being refused.
  def criar_construcao
    oxford, lona, papel, filme = cadastrar_materiais(%w[oxford_branco lona papel], "filme_35" => FILME_DE_35_MICRAS)
    estocar(papel, METROS_DA_ORDEM)
    anterior = Construcao.excluidos.find_by(exemplo: true)
    return anterior.tap { |construcao| construcao.restaurar!(**@autoria) } if anterior

    Construcao.new(preco_final: PRECO_FINAL, exemplo: true).tap do |construcao|
      construcao.definir_camadas([ { materia_prima: oxford, lado: "trama" }, { materia_prima: lona, ligante: filme } ])
      construcao.save!
    end
  end

  # The components come into the stock, then the ordem makes the dublado.
  def fazer_a_ordem(construcao)
    ComponentesDaDublagem.new(construcao).each { |componente| estocar(componente.materia_prima, METROS_DA_ORDEM * componente.por_metro, client: componente.client) }
    ordem = OrdemDublagem.create!(construcao: construcao, metros: METROS_DA_ORDEM, gerada_por: @autoria[:user])
    ordem.marcar_feita!(metros: METROS_DA_ORDEM, user: @autoria[:user])
  end

  def criar_obra(construcao)
    arte = Arte.novo_do_tipo("corrida").tap { |nova| nova.materia_prima = construcao.superficie.materia_prima }.tap(&:save!)
    arquivo = arte.arquivos.build(client: @client, nome: "Estampa dublada de exemplo", exemplo: true)
    @amostras.amostra(0, 300) { |upload| subir_e_processar(arquivo, upload) }
    arquivo.reload
  end

  def pedido_em(estado, arquivo, construcao)
    pedido = Pedido.create!(client: @client, tipo: "tecido", exemplo: true, dono_tecido: "empresa")
    pedido.itens_pedido.create!(arquivo: arquivo, materia_prima: construcao.superficie.materia_prima, construcao: construcao, metros: metros_com_minimo(METROS_DO_PEDIDO))
    return pedido if estado == "rascunho"

    bloqueios = PedidoBloqueiosTecido.call(pedido)
    raise "sample pedido #{pedido.uuid} can't be confirmed: #{bloqueios.map(&:descricao).to_sentence}" if bloqueios.any?

    ConfirmarPedidoSemCorte.call(pedido)
    SaidaDoPedido.call(pedido.reload)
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
end
