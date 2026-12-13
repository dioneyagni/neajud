# Etapa 2.14 (3/3c2): the photo of the finished shoe, sent straight to an arte
# from its page. Reference material (a complemento tied to the arte, never an
# arte or a corte); to take it off, "Dispensar" (DispensasDeFotoController).
#
# Usage: POST /arquivos/:arquivo_id/tenis_pronto (foto)
class TenisProntosController < ApplicationController
  exige :artes, :editar
  exige_equipe

  EXTENSOES = %w[jpg jpeg png webp tif tiff].freeze

  def create
    arquivo = visiveis(Arquivo).ativos.where(category: "artes").por_uuid!(params[:arquivo_id])
    foto = params[:foto]
    erro = recusa(foto)
    return redirect_to arquivo_path(arquivo), alert: erro if erro

    salvo = ArquivoUploadService.call(foto, remote_ip: request.remote_ip,
                                            arquivo: Arquivo.new(client_id: arquivo.client_id, category: "complemento", foto_da_arte_id: arquivo.arte_id))
    return redirect_to arquivo_path(arquivo), alert: salvo.errors.full_messages.to_sentence unless salvo.persisted?

    redirect_to arquivo_path(arquivo), notice: "Photo of the finished shoe added to #{arquivo.arte.titulo}."
  end

  private

  def recusa(foto)
    return "Choose the photo of the finished shoe." unless foto.respond_to?(:original_filename)

    extensao = File.extname(foto.original_filename).delete(".").downcase
    return "#{foto.original_filename}: expected an image (#{EXTENSOES.join(', ')}), got .#{extensao}." unless EXTENSOES.include?(extensao)

    erro = ArquivoUploadService.erro_de_tipo(extensao, foto)
    "#{foto.original_filename}: #{erro.last}." if erro
  end
end
