# The sample data of a calçado factory (Primeiros passos 4/6c, decided
# 02/12/2026; "enxuto"): a molde with its Lateral and Língua, a corte of each
# (the sample DXF, organized as 29-30), one arte with a file per part, priced
# per pair, and four pedidos of it — rascunho, confirmado, em produção
# (Impressão done) and entregue (every stage done, the Conferência counting
# all). The upload, processing and organizing go through the app's own
# services; all marked `exemplo`.
#
# Usage: ExemploCalcado.new(client: cliente, amostras: AmostrasDoExemplo.new, autoria: { changed_by: "exemplo" }).criar!
class ExemploCalcado
  PARTES = %w[Lateral Língua].freeze
  NUMEROS = %w[29 30].freeze
  PARES = 10
  PRECO_DO_PAR = 25
  METROS_EM_ESTOQUE = 200

  def initialize(client:, amostras:, autoria:)
    @client = client
    @amostras = amostras
    @autoria = autoria
  end

  def criar!
    tecido, papel = materiais
    estocar(tecido, client: @client)
    estocar(papel)
    molde = criar_molde
    pecas = PARTES.map { |nome| Peca.find_or_create_by!(nome: nome) }
    cortes = pecas.to_h { |peca| [ peca, criar_corte(molde, peca) ] }
    arquivos = criar_arte(molde, cortes)
    %w[rascunho confirmado em_producao entregue].map { |estado| pedido_em(estado, arquivos.first, tecido) }
  end

  private

  def materiais
    ids = ConteudoDoAssistente.materiais.slice("oxford_branco", "papel")
    grupos = ConteudoDoAssistente.grupos.select { |g| ids.values.map { |m| m[:grupo] }.include?(g[:nome]) }
    cadastro = CadastroDeMateriais.new(grupos: grupos, materiais: ids).call
    cadastro[:materiais].values_at("oxford_branco", "papel").tap { |lista| raise "sample materials not registered: #{cadastro[:recusados].inspect}" if lista.any?(&:nil?) }
  end

  def estocar(material, client: nil)
    MovimentoEstoque.create!(materia_prima: material, client: client, da_empresa: client.nil?, tipo: "entrada", quantidade: METROS_EM_ESTOQUE)
  end

  # Any official modelo whose produto's grade has the sample's numbers.
  def modelo_do_exemplo
    Modelo.ativos.includes(:produto).find { |modelo| (NUMEROS - modelo.produto.grade.to_a).empty? } ||
      raise("no official modelo with sizes #{NUMEROS.join(", ")} in its grade: run bin/rails catalogo:sincronizar")
  end

  def criar_molde
    modelo = modelo_do_exemplo
    molde = Molde.create!(client: @client, modelo: modelo, sufixo: "Exemplo", tamanho_inicial: NUMEROS.first, tamanho_final: NUMEROS.last, exemplo: true)
    PARTES.each { |nome| molde.molde_pecas.create!(peca: Peca.find_or_create_by!(nome: nome)) }
    molde.faixas_de_preco.create!(tamanho_inicial: NUMEROS.first, tamanho_final: NUMEROS.last, preco_par: PRECO_DO_PAR)
    molde
  end

  # The corte of a part, organized like the Mold Organization form saves it.
  def criar_corte(molde, peca)
    corte = Arquivo.new(client: @client, exemplo: true, tipo_corte: "apenas_corte")
    @amostras.corte { |upload| subir(corte, upload) }
    ArquivoProcessingJob.perform_now(corte.approved_version_id)
    TamanhoReplacementService.new(corte.reload, { "0" => { "tamanhos" => NUMEROS.last } }, tipo: "par").call
    corte.update!(organized: true, modelo: molde.modelo, peca: peca, tipo_grade: "par")
    corte.moldes << molde
    PreparacaoTamanhosJob.perform_now(corte.id, false)
    corte.reload
  end

  def criar_arte(molde, cortes)
    arte = nil
    cortes.map.with_index do |(peca, corte), indice|
      @amostras.amostra(indice, 80) do |upload|
        arquivo = Arquivo.new(client: @client, molde: molde, peca: peca, tamanho: corte.tamanhos.first, nome: "Estampa de exemplo", exemplo: true, arte: arte)
        subir(arquivo, upload)
        ArquivoProcessingJob.perform_now(arquivo.approved_version_id)
        arte ||= arquivo.arte
        arquivo.reload
      end
    end
  end

  def subir(arquivo, upload)
    ArquivoUploadService.call(upload, remote_ip: @autoria[:changed_by], arquivo: arquivo)
    raise "sample file #{arquivo.filename.inspect} not saved: #{arquivo.errors.full_messages.to_sentence}" unless arquivo.persisted?
  end

  def pedido_em(estado, arquivo, tecido)
    pedido = Pedido.create!(client: @client, exemplo: true)
    item = pedido.itens_pedido.create!(arquivo: arquivo, materia_prima: tecido)
    item.compor_pecas!(MoldeComposicaoService.call(arquivo))
    item.grades.create!(tamanho_nome: NUMEROS.last, quantidade: PARES)
    return pedido if estado == "rascunho"

    ConfirmarPedidoCalcado.call(pedido)
    avancar(pedido.reload, estado)
  end

  def avancar(pedido, estado)
    return pedido if estado == "confirmado"

    baixar(pedido, "impressao")
    return pedido.reload if estado == "em_producao"

    %w[corte estamparia].each { |etapa| baixar(pedido, etapa) }
    contar_na_conferencia(pedido)
    EntregarPedidoService.call(pedido.reload, confirmar: true, user: @autoria[:user])
    pedido.reload
  end

  def contar_na_conferencia(pedido)
    linhas = LinhasDeProducao.call(pedido, EtapasProducao.etapa("calcado", "conferencia")).map(&:chave)
    baixa = RegistrarBaixaService.call(pedido, etapa: "conferencia", nivel: "pedido", medida: (PARES * linhas.size).to_s, contagens: linhas.index_with { PARES.to_s }, **@autoria)
    raise "sample Conferência of pedido #{pedido.uuid} refused: #{baixa.mensagem}" unless baixa.estado == :ok
  end

  def baixar(pedido, etapa)
    baixa = RegistrarBaixaService.call(pedido, etapa: etapa, nivel: "pedido", medida: "20", confirmar: true, **@autoria)
    raise "sample baixa #{etapa} of pedido #{pedido.uuid} refused: #{baixa.mensagem}" unless baixa.estado == :ok
  end
end
