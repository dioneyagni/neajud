# Sample data (Primeiros passos 3/6): each person shows or hides it; only the
# dono erases it (to the Lixeira).
class ExemploController < ApplicationController
  # Reads no client records: the toggle is the person's own preference and the
  # erase works on the marked rows by ExemploDaEmpresa.
  nao_le_registros
  exige_equipe
  exige_dono only: :destroy

  # Usage: PATCH /exemplo (mostrar=0|1)
  def update
    Current.user.update!(mostra_exemplo: params[:mostrar] == "1")
    redirect_back_or_to root_path, status: :see_other
  end

  # Usage: DELETE /exemplo
  def destroy
    apagados = ExemploDaEmpresa.apagar!(**autoria)
    redirect_back_or_to root_path, status: :see_other, notice: "O exemplo foi apagado (#{apagados} registros, na Lixeira)."
  end
end
