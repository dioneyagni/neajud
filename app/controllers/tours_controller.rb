# Marks a page tour as seen (Primeiros passos 6/6), so it stops opening by
# itself on that page. The "?" in the header replays it without this.
class ToursController < ApplicationController
  # Reads no client records: it only writes the person's own "seen" list.
  nao_le_registros
  exige_equipe

  # Usage: POST /tours?parte=painel → 204; an id with no tour in the map → 422
  def create
    parte = MapaDoSistema.partes[params[:parte].to_s]
    return head :unprocessable_content unless parte&.tour&.any?

    Current.user.viu_o_tour!(parte.id)
    head :no_content
  end
end
