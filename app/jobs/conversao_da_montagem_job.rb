# Etapa 2.14 (conversão): the montagem's PDF, out of the request (AGENTS.md: no
# AI/PDF processing inside it). A failure is logged on one line with the uuid and
# marked on the arquivo; the page shows it and offers to try again.
class ConversaoDaMontagemJob < ApplicationJob
  queue_as :default

  def perform(arquivo_id, conversor: ConversorDeMontagem.new)
    arquivo = Arquivo.find(arquivo_id)
    ConversaoDaMontagem.call(arquivo, conversor: conversor)
  rescue StandardError => e
    Rails.logger.error "[ConversaoDaMontagemJob] failed montagem #{arquivo&.uuid || arquivo_id}: #{e.class}: #{e.message}"
    arquivo&.update_columns(pdf_estado: "falhou")
  ensure
    CanaisAoVivo.recarregar(arquivo.reload) if arquivo
  end
end
