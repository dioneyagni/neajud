# Etapa 2.14 (3/3b): resolves a photo of a montagem from the /pendencias list
# (ResolverFoto): molde + número + nome + production file become an approved arte.
class ResolucoesDeFotoController < ApplicationController
  exige :artes, :editar
  exige_equipe

  # The picker of "escolher arte que já existe" (same molde → referência → arte as the pedido's).
  # Usage: GET /arquivos/:arquivo_id/resolucao/artes.json?molde_uuid=…&referencia_uuid=…
  def artes
    molde = visiveis(Molde).ativos.por_uuid!(params[:molde_uuid])
    artes = visiveis(Arquivo).ativos.where(category: "artes", molde: molde)
    artes = artes.where(referencia: molde.referencias.por_uuid!(params[:referencia_uuid])) if params[:referencia_uuid].present?
    render json: { referencias: molde.referencias.order(:nome).map { |r| { uuid: r.uuid, nome: r.nome } },
                   artes: artes.principais_das_artes.includes(:arte, :referencia, molde: :modelo).order(:nome).map { |a| arte_json(a) } }
  end

  # Usage: POST /arquivos/:arquivo_id/resolucao (molde_uuid, numero, nome, original_file)
  #        POST /arquivos/:arquivo_id/resolucao (arte_uuid) — an arte that already exists
  def create
    foto = foto_pendente
    return ligar_a_arte_existente(foto) if params[:arte_uuid].present?

    molde = visiveis(Molde).ativos.por_uuid!(params[:molde_uuid]) if params[:molde_uuid].present?
    resolucao = ResolverFoto.call(foto, molde: molde, numero: params[:numero], nome: params[:nome], upload: params[:original_file],
                                        user: Current.user, remote_ip: request.remote_ip)
    return redirect_to pendencias_path, alert: resolucao.errors.to_sentence unless resolucao.ok?

    redirect_to pendencias_path, notice: "Arte created: #{resolucao.arquivo.arte.titulo} (approved, production file linked)."
  end

  private

  def foto_pendente
    visiveis(Arquivo).ativos.where(category: "complemento").where.not(montagem_id: nil).por_uuid!(params[:arquivo_id])
  end

  def ligar_a_arte_existente(foto)
    arquivo = visiveis(Arquivo).ativos.where(category: "artes").por_uuid!(params[:arte_uuid])
    erros = LigarFotoAArte.call(foto, arquivo)
    return redirect_to pendencias_path, alert: erros.to_sentence if erros.any?

    redirect_to pendencias_path, notice: "Photo linked to #{arquivo.arte.titulo} as its foto do tênis aprovado."
  end

  def arte_json(arquivo)
    { arquivo_uuid: arquivo.uuid, titulo: arquivo.arte.titulo, resumo: helpers.resumo_da_arte(arquivo),
      preview: (preview_arquivo_path(arquivo) if arquivo.preview_file.present?) }
  end
end
