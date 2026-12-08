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

    send_file caminho_do_pdf, type: "application/pdf", disposition: "attachment", filename: "#{@arquivo.filename}.pdf"
  end

  def create
    @arquivo.pedir_pdf! unless @arquivo.gerando_pdf?
    redirect_to arquivo_path(@arquivo)
  end

  private

  # Always inside the storage folder (the path is built from stored ids, never user text).
  def caminho_do_pdf
    caminho = File.expand_path(@arquivo.pdf_path)
    raise ActionController::MissingFile, "pdf outside storage: #{caminho}" unless caminho.start_with?("#{ArquivoVersion::STORAGE_BASE}/")

    caminho
  end

  def set_montagem
    @arquivo = visiveis(Arquivo).ativos.find_by!(uuid: params[:arquivo_id])
    head :not_found unless @arquivo.converte_para_pdf?
  end
end
