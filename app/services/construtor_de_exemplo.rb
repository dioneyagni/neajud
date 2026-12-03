# What the builders of the sample data share (ExemploDtf, ExemploTecido,
# ExemploCalcado, ExemploDublagem — Primeiros passos 4/6): registering the
# wizard's materials, stocking them, uploading a sample file through the
# app's own flow, registering a baixa and the dono's minimum meters. The
# including class holds @autoria ({ changed_by:, user: }) and @client.
module ConstrutorDeExemplo
  METROS_EM_ESTOQUE = 200

  private

  # The materials of the wizard's file (plus `extras`, keyed likewise), by
  # key, in the order asked; one refused is a failure naming why.
  # Usage: oxford, papel = cadastrar_materiais(%w[oxford_branco papel])
  def cadastrar_materiais(chaves, extras = {})
    dados = ConteudoDoAssistente.materiais.slice(*chaves).merge(extras)
    grupos = ConteudoDoAssistente.grupos.select { |grupo| dados.values.map { |material| material[:grupo] }.include?(grupo[:nome]) }
    cadastro = CadastroDeMateriais.new(grupos: grupos, materiais: dados).call
    cadastro[:materiais].values_at(*chaves, *extras.keys).tap do |lista|
      raise "sample materials not registered: #{cadastro[:recusados].inspect}" if lista.any?(&:nil?)
    end
  end

  # A client's own fabric comes in with its client; the rest is the empresa's.
  def estocar(material, metros = METROS_EM_ESTOQUE, client: nil)
    MovimentoEstoque.create!(materia_prima: material, client: client, da_empresa: client.nil?, tipo: "entrada", quantidade: metros)
  end

  # The upload flow of a gallery file, then its processing here, in the job —
  # never also queued: both would write the version's metadata (CI of #243).
  def subir_e_processar(arquivo, upload)
    ArquivoUploadService.call(upload, remote_ip: @autoria[:changed_by], arquivo: arquivo, em_fila: false)
    raise "sample file #{arquivo.filename.inspect} not saved: #{arquivo.errors.full_messages.to_sentence}" unless arquivo.persisted?

    ArquivoProcessingJob.perform_now(arquivo.approved_version_id)
  end

  def baixar(pedido, etapa, medida)
    baixa = RegistrarBaixaService.call(pedido, etapa: etapa, nivel: "pedido", medida: medida, confirmar: true, **@autoria)
    raise "sample baixa #{etapa} of pedido #{pedido.uuid} refused: #{baixa.mensagem}" unless baixa.estado == :ok
  end

  # At least the dono's minimum per item (Parâmetros "Tecido"): a sample the
  # factory's own rule refuses couldn't be confirmed.
  def metros_com_minimo(metros)
    [ metros.to_d, Empresa.atual&.metragem_minima_tecido.to_d ].max
  end

  # The meters of film or fabric a pedido's items add up to, as typed ("15,5").
  def metros_do_pedido(pedido)
    format("%.1f", pedido.itens_pedido.sum(:metros)).tr(".", ",")
  end
end
