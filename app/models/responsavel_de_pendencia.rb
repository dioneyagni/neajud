# Who answers for an área of pendências (Etapa 2.13, 2/3, decided 04/12/2026):
# a função and, optionally, one person of it — área > função > pessoa, the
# most specific wins. Without a person, everyone of the função sees them;
# without a função, the área is "sem responsável". A person who left the
# função or was deactivated stops counting by itself (`pessoa`).
#
# Usage: ResponsavelDePendencia.create!(area: "preco", funcao: atendimento, user: ana)
#        responsavel.pessoa # => ana, or nil when she is no longer in the função
class ResponsavelDePendencia < ApplicationRecord
  include GeraUuid
  include AtribuiPorUuid
  include ReferenciaAtiva

  self.table_name = "responsaveis_de_pendencia"

  belongs_to :funcao, optional: true
  belongs_to :user, optional: true
  atribui_por_uuid :funcao, :user
  recusa_excluido :funcao

  validates :area, inclusion: { in: ->(_) { PendenciasAbertas::AREAS.keys.map(&:to_s) }, message: "%{value} is not an área of pendências" }
  validates :area, uniqueness: true
  validate :pessoa_da_funcao

  # The person while she is active and still has the função; else nil (the
  # função as a whole answers).
  def pessoa
    return unless user&.ativo? && funcao && user.vinculo&.funcao_id == funcao_id

    user
  end

  private

  def pessoa_da_funcao
    return unless user
    return errors.add(:user, "choose a função before the person") unless funcao

    errors.add(:user, "#{user.nome} is not an active #{funcao.nome}") unless pessoa
  end
end
