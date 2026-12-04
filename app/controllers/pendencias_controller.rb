# The team's list of everything pending in the pedidos not yet confirmed
# (Etapa 2.13, 1/3): read only, computed, closes by itself. The cliente final
# has his own "Falta para confirmar" on his pedido and never sees this page.
class PendenciasController < ApplicationController
  exige :pedidos, :ver
  exige_equipe

  # Usage: GET /pendencias (?area=preco)
  def index
    @area = params[:area].to_s.to_sym if PendenciasAbertas::AREAS.key?(params[:area].to_s.to_sym)
    @resultado = PendenciasAbertas.call(visiveis(Pedido).ativos, area: @area)
  end
end
