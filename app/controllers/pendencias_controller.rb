# The team's list of everything pending in the pedidos not yet confirmed
# (Etapa 2.13, 1/3): read only, computed, closes by itself. The cliente final
# has his own "Falta para confirmar" on his pedido and never sees this page.
# 2/3: each área has a responsável (função, then a person of it), edited here
# by whoever manages users; "Minhas" and "Sem responsável" filter by it.
class PendenciasController < ApplicationController
  exige :pedidos, :ver
  exige_equipe
  exige_acao :gerenciar_usuarios, only: :responsavel

  # Usage: GET /pendencias (?area=preco, ?ver=minhas|sem_responsavel|todas)
  # 3/3: with no filter it opens on "Minhas" when the person has any; `ver=todas` is the way to see all.
  def index
    @fotos = FotosPendentes.call(visiveis(Arquivo), quem: quem_responde_pela_pendencia)
    @area = params[:area].to_s.to_sym if PendenciasAbertas::AREAS.key?(params[:area].to_s.to_sym)
    @ver = params[:ver].to_s.to_sym if PendenciasAbertas::VISOES.include?(params[:ver].to_s.to_sym)
    @ver = :minhas if params[:area].blank? && params[:ver].blank? && tem_minhas?
    @resultado = minhas_pendencias.filtrado_por(area: @area, ver: @ver)
    @moldes = visiveis(Molde).ativos.includes(:client).order(:nome) if @fotos.total.positive? && pode?(:artes, :editar)
    preparar_responsaveis if pode_acao?(:gerenciar_usuarios)
  end

  # Usage: PATCH /pendencias/responsaveis/:area (funcao_uuid, user_uuid; blank = none)
  def responsavel
    area = params[:area].to_s
    return head :not_found unless PendenciasAbertas::AREAS.key?(area.to_sym)

    linha = visiveis(ResponsavelDePendencia).find_or_initialize_by(area: area)
    linha.assign_attributes(funcao_uuid: params[:funcao_uuid], user_uuid: params[:user_uuid])
    linha.user = nil if linha.persisted? && linha.funcao_id_changed?
    if linha.save
      redirect_to pendencias_path, notice: "Responsável por #{PendenciasAbertas::ROTULOS[area.to_sym]} salvo."
    else
      redirect_to pendencias_path, alert: linha.errors.full_messages.to_sentence
    end
  end

  private

  # 2.14: the received photos count as "mine" too (3/3b: and in the header's badge).
  def tem_minhas?
    minhas_pendencias.contagem_de(:minhas).positive? || (@fotos.minha && @fotos.total.positive?)
  end

  def preparar_responsaveis
    @funcoes = visiveis(Funcao).ativos.da_equipe.order(:nome)
    @linhas = visiveis(ResponsavelDePendencia).includes(:funcao, :user).index_by { |r| r.area.to_sym }
    @pessoas = visiveis(User).ativos.da_equipe.includes(:vinculos).group_by { |u| u.vinculo&.funcao_id }
  end
end
