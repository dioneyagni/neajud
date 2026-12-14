# Etapa 2.14 (montagem vetorial): renders a marked area out of the request
# (AGENTS.md: no PDF processing inside it). A failure is logged on one line with
# the uuid and marked on the recorte; /pendencias shows it and offers to try again.
class RecorteDaMontagemJob < ApplicationJob
  queue_as :default

  def perform(recorte_id, renderizador: RenderizadorDeRecorte.new)
    recorte = RecorteDaMontagem.find(recorte_id)
    GeracaoDoRecorte.call(recorte, renderizador: renderizador)
  rescue StandardError => e
    Rails.logger.error "[RecorteDaMontagemJob] failed recorte #{recorte&.uuid || recorte_id}: #{e.class}: #{e.message}"
    recorte&.update_columns(estado: "falhou")
  ensure
    CanaisAoVivo.recarregar(recorte.arquivo.reload) if recorte
  end
end
