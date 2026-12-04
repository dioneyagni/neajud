# Resolves the responsável of an área's pendências and whether they are a
# person's (Etapa 2.13, 2/3). Reads the five rows once.
#
# Usage: quem = QuemRespondePelaPendencia.new(visiveis(ResponsavelDePendencia), usuario)
#        quem.rotulo(:preco) # => "Ana" · "Atendimento" · "sem responsável"
#        quem.minha?(:preco) # => true when the signed-in person answers for it
class QuemRespondePelaPendencia
  SEM_RESPONSAVEL = "sem responsável".freeze

  def initialize(responsaveis, usuario)
    @linhas = responsaveis.includes(:funcao, :user).index_by { |r| r.area.to_sym }
    @usuario = usuario
  end

  def responsavel?(area)
    funcao_de(area).present?
  end

  def rotulo(area)
    return SEM_RESPONSAVEL unless responsavel?(area)

    pessoa = @linhas[area].pessoa
    pessoa ? pessoa.nome : funcao_de(area).nome
  end

  def minha?(area)
    return false unless @usuario && responsavel?(area)

    pessoa = @linhas[area].pessoa
    pessoa ? pessoa.id == @usuario.id : @usuario.vinculo&.funcao_id == funcao_de(area).id
  end

  private

  def funcao_de(area)
    funcao = @linhas[area]&.funcao
    funcao unless funcao&.excluido?
  end
end
