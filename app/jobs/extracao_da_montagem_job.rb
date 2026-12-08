# Etapa 2.14 (2/3): extracts a montagem's photos out of the request (AGENTS.md:
# no AI/PDF processing inside it). A failure is logged on one line with the
# uuid and marked on the arquivo; the page shows it.
class ExtracaoDaMontagemJob < ApplicationJob
  queue_as :default

  def perform(arquivo_id, extrator: ExtratorDeMontagem.new)
    arquivo = Arquivo.find(arquivo_id)
    ExtracaoDaMontagem.call(arquivo, extrator: extrator)
  rescue StandardError => e
    Rails.logger.error "[ExtracaoDaMontagemJob] failed montagem #{arquivo&.uuid || arquivo_id}: #{e.class}: #{e.message}"
    arquivo&.update_columns(extracao_estado: "falhou")
  ensure
    CanaisAoVivo.recarregar(arquivo.reload) if arquivo
  end
end
