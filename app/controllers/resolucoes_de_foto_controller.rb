# Etapa 2.14 (3/3b): resolves a photo of a montagem from the /pendencias list
# (ResolverFoto): molde + número + nome + production file become an approved arte.
class ResolucoesDeFotoController < ApplicationController
  exige :artes, :editar
  exige_equipe

  # Usage: POST /arquivos/:arquivo_id/resolucao (molde_uuid, numero, nome, original_file)
  def create
    foto = visiveis(Arquivo).ativos.where(category: "complemento").where.not(montagem_id: nil).por_uuid!(params[:arquivo_id])
    molde = visiveis(Molde).ativos.por_uuid!(params[:molde_uuid]) if params[:molde_uuid].present?
    resolucao = ResolverFoto.call(foto, molde: molde, numero: params[:numero], nome: params[:nome], upload: params[:original_file],
                                        user: Current.user, remote_ip: request.remote_ip)
    return redirect_to pendencias_path, alert: resolucao.errors.to_sentence unless resolucao.ok?

    redirect_to pendencias_path, notice: "Arte created: #{resolucao.arquivo.arte.titulo} (approved, production file linked)."
  end
end
