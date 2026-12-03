# The page tour the layout draws (Primeiros passos 6/6): the first part of
# the map with a tour whose page is the one being shown.
module TourHelper
  # Usage: tour_da_pagina&.id # => "painel" on /painel, nil on a page with no tour
  def tour_da_pagina
    return if Current.user.nil? || cliente_final? || params[:passeio].present?

    MapaDoSistema.partes.values.find do |parte|
      parte.tour.any? && parte.pagina && parte_ao_alcance?(parte) && public_send("#{parte.pagina}_path") == request.path
    end
  end

  # Opens by itself on a first visit (unless the environment turns it off, the
  # E2E server), or whenever the "?" asks (?tour=1).
  def tour_abre_agora?(parte)
    return true if params[:tour].present?

    Rails.configuration.x.tours_automaticos != false && !Current.user.viu_o_tour?(parte.id)
  end

  def passos_do_tour(parte)
    parte.tour.map { |passo| { texto: passo.texto, alvo: passo.alvo } }
  end
end
