# Etapa 2.14 (montagem vetorial): marks areas over the PDF of a montagem that did
# not extract; each one becomes a complemento photo (RecorteDaMontagemJob) for the
# team's /pendencias list. "Resolver" is the one of any photo.
# Usage: GET /arquivos/:arquivo_id/recortes/new, POST /arquivos/:arquivo_id/recortes
#        (areas: JSON [{x, y, largura, altura}, …] in proportions 0..1),
#        POST /arquivos/:arquivo_id/recortes/:uuid/repetir
class RecortesDaMontagemController < ApplicationController
  exige :artes, :editar
  exige_equipe
  before_action :set_montagem

  def new; end

  def create
    recortes = areas_marcadas.map { |area| @arquivo.recortes.build(area) }
    return redirect_to new_arquivo_recorte_path(@arquivo), alert: "Mark at least one valid area before generating." if recortes.empty? || recortes.any?(&:invalid?)

    recortes.each { |recorte| recorte.save! && recorte.pedir! }
    redirect_to pendencias_path, notice: "#{recortes.size} #{recortes.size == 1 ? 'area' : 'areas'} being cut from #{@arquivo.filename}."
  end

  def repetir
    recorte = @arquivo.recortes.por_uuid!(params[:uuid])
    recorte.pedir! unless recorte.gerando?
    redirect_to pendencias_path
  end

  private

  # Only the four numbers of each area are read; anything else in the JSON is dropped.
  def areas_marcadas
    lista = JSON.parse(params[:areas].to_s)
    Array(lista).filter_map do |a|
      a.slice("x", "y", "largura", "altura").transform_values { |v| Float(v) } if a.is_a?(Hash)
    end
  rescue JSON::ParserError, ArgumentError, TypeError
    []
  end

  def set_montagem
    @arquivo = visiveis(Arquivo).ativos.por_uuid!(params[:arquivo_id])
    return head :not_found unless @arquivo.converte_para_pdf?

    redirect_to arquivo_path(@arquivo), alert: "Make the montagem's PDF first; the areas are marked over it." unless @arquivo.pdf_pronto?
  end
end
