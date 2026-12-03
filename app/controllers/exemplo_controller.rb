# Sample data (Primeiros passos 3/6, 4/6a): each person shows or hides it;
# only the dono creates it and erases it (to the Lixeira).
class ExemploController < ApplicationController
  # Reads no client records: the toggle is the person's own preference and the
  # erase works on the marked rows by ExemploDaEmpresa.
  nao_le_registros
  exige_equipe
  exige_dono only: %i[create destroy]

  # Usage: PATCH /exemplo (mostrar=0|1)
  def update
    Current.user.update!(mostra_exemplo: params[:mostrar] == "1")
    redirect_back_or_to root_path, status: :see_other
  end

  # Usage: POST /exemplo — the job creates it; the banner shows when it ends.
  def create
    CriarExemploJob.perform_later(Current.user.id, request.remote_ip)
    redirect_back_or_to edit_parametros_path, status: :see_other, notice: "Criando o exemplo… o aviso no topo da página aparece quando terminar."
  end

  # Usage: DELETE /exemplo
  def destroy
    apagados = ExemploDaEmpresa.apagar!(**autoria)
    redirect_back_or_to root_path, status: :see_other, notice: "O exemplo foi apagado (#{apagados} registros, na Lixeira)."
  end
end
