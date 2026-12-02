# The sample data of a DTF factory (Primeiros passos 4/6a, decided
# 02/12/2026; "enxuto"): one etiqueta in two sizes and four pedidos, one per
# stage of the cycle — rascunho, confirmado, em produção (Impressão done) and
# entregue. Everything goes through the app's own services, so it is as valid
# as what a person would make, and marked `exemplo`.
#
# Usage: ExemploDtf.new(client: cliente, amostras: AmostrasDoExemplo.new, autoria: { changed_by: "exemplo" }).criar!
class ExemploDtf
  TAMANHOS = { "P" => 40, "M" => 60 }.freeze
  QUANTIDADES = { "P" => 120, "M" => 60 }.freeze
  # The film the Impressão baixa reports, in meters.
  METROS_DE_FILME = "1,5".freeze

  def initialize(client:, amostras:, autoria:)
    @client = client
    @amostras = amostras
    @autoria = autoria
  end

  def criar!
    @client.update!(preco_metro_dtf: 120, preco_corte_dtf: 0.05)
    arte = criar_etiqueta
    %w[rascunho confirmado em_producao entregue].map { |estado| pedido_em(estado, arte) }
  end

  private

  def criar_etiqueta
    arte = Arte.create!(tipo: "dtf")
    TAMANHOS.each_with_index do |(rotulo, lado_mm), indice|
      @amostras.amostra(indice, lado_mm) { |upload| subir(arte, rotulo, upload) }
    end
    arte.reload
  end

  def subir(arte, rotulo, upload)
    arquivo = arte.arquivos.build(client: @client, tamanho_rotulo: rotulo, nome: "Etiqueta de exemplo", exemplo: true)
    ArquivoUploadService.call(upload, remote_ip: @autoria[:changed_by], arquivo: arquivo)
    raise "sample file #{rotulo} not saved: #{arquivo.errors.full_messages.to_sentence}" unless arquivo.persisted?

    ArquivoProcessingJob.perform_now(arquivo.approved_version_id)
  end

  def pedido_em(estado, arte)
    pedido = Pedido.create!(client: @client, tipo: "dtf", entrega: "rolo", exemplo: true)
    arte.arquivos.each { |arquivo| pedido.itens_pedido.create!(arquivo: arquivo).grades.create!(tamanho_nome: arquivo.tamanho_rotulo, quantidade: QUANTIDADES.fetch(arquivo.tamanho_rotulo)) }
    return pedido if estado == "rascunho"

    ConfirmarPedidoSemCorte.call(pedido)
    avancar(pedido.reload, estado)
  end

  def avancar(pedido, estado)
    return pedido if estado == "confirmado"

    baixa = RegistrarBaixaService.call(pedido, etapa: "impressao", nivel: "pedido", medida: METROS_DE_FILME, confirmar: true, **@autoria)
    raise "sample baixa of pedido #{pedido.uuid} refused: #{baixa.mensagem}" unless baixa.estado == :ok

    return pedido.reload if estado == "em_producao"

    EntregarPedidoService.call(pedido.reload, confirmar: true, user: @autoria[:user])
    pedido.reload
  end
end
