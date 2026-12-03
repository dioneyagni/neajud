# The welcome screen (Primeiros passos 5/6a, Q6 decided 20/11/2026): each team
# member sees it once — the dono right after the wizard, the others at their
# first sign-in — with shortcuts and, for the dono, the sample data button.
# Opening it is what marks it seen, so a shortcut click never brings it back.
class BoasVindasController < ApplicationController
  # Reads no client records: it only lists links the person may take.
  nao_le_registros
  exige_equipe

  # Usage: GET /boas_vindas
  def show
    Current.user.update!(boas_vindas_pendente: false) if Current.user.boas_vindas_pendente
    @atalhos = AtalhosDeBoasVindas::PARTES
  end
end
