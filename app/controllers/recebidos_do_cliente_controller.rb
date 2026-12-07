# Etapa 2.14 (1/3): the montagem (.cdr/.ai) a cliente sent, kept on his page
# as a complemento: reference material, never an arte or a corte.
# Usage: POST /clients/:id/recebidos with arquivo[original_file]
class RecebidosDoClienteController < ApplicationController
  exige :artes, :editar, only: :create
  exige_equipe only: :create

  def create
    client = visiveis(Client).ativos.por_uuid!(params[:id])
    upload = params.dig(:arquivo, :original_file)
    return voltar(client, alert: "Choose a file (.cdr or .ai) to send.") if upload.blank?
    return voltar(client, alert: "#{upload.original_filename} is not a montagem; expected .cdr or .ai.") unless complemento?(upload)

    arquivo = ArquivoUploadService.call(upload, remote_ip: request.remote_ip, arquivo: visiveis(Arquivo).new(client: client))
    return voltar(client, alert: arquivo.errors.full_messages.to_sentence) unless arquivo.persisted?

    voltar(client, notice: "#{arquivo.filename}.#{arquivo.extension} received.")
  end

  private

  def complemento?(upload)
    FileCategory.for_extension(File.extname(upload.original_filename).delete(".")) == "complemento"
  end

  def voltar(client, **mensagem)
    redirect_to client_path(client, anchor: "arquivos-recebidos"), **mensagem
  end
end
