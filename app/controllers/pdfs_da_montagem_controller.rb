# Etapa 2.14 (conversão): the PDF of a montagem .cdr — the whole drawing, to keep
# editing elsewhere. Download follows the original's permission (the PDF is its
# content); asking to make it is the team's (Artes: editar).
# Usage: GET /arquivos/:arquivo_id/pdf, POST /arquivos/:arquivo_id/pdf
class PdfsDaMontagemController < ApplicationController
  before_action :set_montagem
  exige_baixar_original only: :show
  exige :artes, :editar, only: :create
  exige_equipe only: :create

  def show
    return head :not_found unless @arquivo.pdf_pronto?

    send_file @arquivo.pdf_path, type: "application/pdf", disposition: "attachment", filename: "#{@arquivo.filename}.pdf"
  end

  def create
    @arquivo.pedir_pdf! unless @arquivo.gerando_pdf?
    redirect_to arquivo_path(@arquivo)
  end

  private

  def set_montagem
    @arquivo = visiveis(Arquivo).ativos.por_uuid!(params[:arquivo_id])
    head :not_found unless @arquivo.converte_para_pdf?
  end
end
