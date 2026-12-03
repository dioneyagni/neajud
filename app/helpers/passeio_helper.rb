# The steps of the tour the person may take (Primeiros passos 5/6b): the
# PasseioDoExemplo steps whose page the person can open, in order.
module PasseioHelper
  # Usage: passos_do_passeio.size # => 4 for the dono
  def passos_do_passeio
    PasseioDoExemplo::PASSOS.select { |passo| parte_ao_alcance?(MapaDoSistema.parte(passo[:parte])) }
  end

  # The step (1-based) the URL asks for, or nil outside the tour.
  def passo_atual_do_passeio
    numero = params[:passeio].to_i
    numero if numero.between?(1, passos_do_passeio.size)
  end
end
