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
  OBRAS = { "corrida" => { metros: 12.5, lado_mm: 300 }, "cor_lisa" => { metros: 3, lado_mm: 200 } }.freeze
  MATERIAIS = %w[oxford_branco papel].freeze
  PRECO_DA_IMPRESSAO = 12
  # Stock that comes in with the sample: more than the four pedidos use.
  METROS_EM_ESTOQUE = 200

  def initialize(client:, amostras:, autoria:)
    @client = client
    @amostras = amostras
    @autoria = autoria
  end

  def criar!
    @client.update!(preco_impressao_metro_tecido: PRECO_DA_IMPRESSAO)
    tecido, papel = materiais
    estocar(tecido, client: @client)
    estocar(papel)
    artes = OBRAS.keys.each_with_index.map { |tipo, indice| criar_obra(tipo, indice, tecido) }
    %w[rascunho confirmado em_producao entregue].map { |estado| pedido_em(estado, artes, tecido) }
  end

  private

  def materiais
    ids = ConteudoDoAssistente.materiais.slice(*MATERIAIS)
    cadastro = CadastroDeMateriais.new(grupos: ConteudoDoAssistente.grupos.select { |g| ids.values.map { |m| m[:grupo] }.include?(g[:nome]) }, materiais: ids).call
    cadastro[:materiais].values_at(*MATERIAIS).tap { |lista| raise "sample materials not registered: #{cadastro[:recusados].inspect}" if lista.any?(&:nil?) }
  end

  def estocar(material, client: nil)
    MovimentoEstoque.create!(materia_prima: material, client: client, da_empresa: client.nil?, tipo: "entrada", quantidade: METROS_EM_ESTOQUE)
  end

  def criar_obra(tipo, indice, tecido)
    arte = Arte.novo_do_tipo(tipo).tap { |nova| nova.materia_prima = tecido }.tap(&:save!)
    @amostras.amostra(indice, OBRAS.fetch(tipo)[:lado_mm]) do |upload|
      arquivo = arte.arquivos.build(client: @client, nome: "#{tipo == 'corrida' ? 'Estampa corrida' : 'Cor lisa'} de exemplo", exemplo: true)
      ArquivoUploadService.call(upload, remote_ip: @autoria[:changed_by], arquivo: arquivo)
      raise "sample file of #{tipo} not saved: #{arquivo.errors.full_messages.to_sentence}" unless arquivo.persisted?

      ArquivoProcessingJob.perform_now(arquivo.approved_version_id)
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

    baixar(pedido, "impressao")
    return pedido.reload if estado == "em_producao"

    baixar(pedido, "calandra")
    EntregarPedidoService.call(pedido.reload, confirmar: true, user: @autoria[:user])
    pedido.reload
  end

  # At least the dono's minimum per item (Parâmetros "Tecido"): a sample that
  # the factory's own rule refuses couldn't be confirmed (E2E of 4/6b, minimum 10 m).
  def metros_da_obra(tipo)
    [ OBRAS.fetch(tipo)[:metros].to_d, Empresa.atual&.metragem_minima_tecido.to_d ].max
  end

  def baixar(pedido, etapa)
    metros = format("%.1f", pedido.itens_pedido.sum(:metros)).tr(".", ",")
    baixa = RegistrarBaixaService.call(pedido, etapa: etapa, nivel: "pedido", medida: metros, confirmar: true, **@autoria)
    raise "sample baixa #{etapa} of pedido #{pedido.uuid} refused: #{baixa.mensagem}" unless baixa.estado == :ok
  end
end
