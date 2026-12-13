# Etapa 2.14 (3/3b3): dispenses what the /pendencias list shows and nobody will
# turn into an arte: a leftover photo of an extracted montagem, or a montagem
# that gave no photos, or a finished-shoe photo sent to an arte (3/c2). Logical deletion only (back through the trash).
#
# Usage: POST /arquivos/:arquivo_id/dispensa
class DispensasDeFotoController < ApplicationController
  exige :artes, :editar
  exige_equipe

  def create
    arquivo = dispensavel.por_uuid!(params[:arquivo_id])
    arquivo.excluir!(**autoria)
    redirect_to pendencias_path, notice: "#{arquivo.filename} dispensed (in the trash)."
  end

  private

  # Photos not yet resolved, or montagens that do not extract; nothing else is a pendência here.
  def dispensavel
    complementos = visiveis(Arquivo).ativos.where(category: "complemento")
    complementos.where(foto_da_arte_id: nil).where.not(montagem_id: nil)
                .or(complementos.where(montagem_id: nil, extracao_estado: %w[sem_fotos falhou]))
                .or(complementos.where(montagem_id: nil).where.not(foto_da_arte_id: nil))
  end
end
