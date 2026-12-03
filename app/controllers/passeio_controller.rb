# The guided tour over the sample data (Primeiros passos 5/6b). POST starts it
# (creating the sample in the job when there is none); GET waits for the
# sample, then sends to the page of the asked step, where the layout draws the
# balloon (?passeio=N).
class PasseioController < ApplicationController
  helper PasseioHelper
  # Reads no client records: it only redirects to pages that read their own.
  nao_le_registros
  exige_equipe

  # Usage: POST /passeio
  def create
    Current.user.update!(mostra_exemplo: true)
    return redirect_to passeio_path(passo: 1), status: :see_other if ExemploDaEmpresa.existe?
    return redirect_to boas_vindas_path, status: :see_other, alert: "Marque o que a fábrica produz para criar o exemplo." unless fabrica_produz_algo?

    CriarExemploJob.perform_later(Current.user.id, request.remote_ip)
    redirect_to passeio_path(passo: 1), status: :see_other
  end

  # Usage: GET /passeio?passo=2 (&tentativa=N while the sample is being made)
  def show
    @tentativa = params[:tentativa].to_i
    return render_espera unless ExemploDaEmpresa.existe?

    passos = helpers.passos_do_passeio
    return redirect_to boas_vindas_path, alert: "Nenhuma tela do passeio está liberada para você." if passos.empty?

    passo = params[:passo].to_i.clamp(1, passos.size)
    parte = MapaDoSistema.parte(passos[passo - 1][:parte])
    redirect_to helpers.caminho_da_parte(parte).sub(/(#.*)?\z/) { "?passeio=#{passo}#{$1}" }
  end

  private

  # CriarExemplo returns :nada_a_criar when no kind has a builder.
  def fabrica_produz_algo?
    produzimos = OQueProduzimos.atual
    CriarExemplo::CONSTRUTORES.keys.any? { |tipo| tipo == "tecido" ? produzimos.tecido? : produzimos.produz?(tipo) }
  end

  def render_espera
    @desistiu = @tentativa >= PasseioDoExemplo::TENTATIVAS_DA_ESPERA
    Rails.logger.error("Passeio gave up waiting for the sample (user #{Current.user.uuid}, #{@tentativa} tries)") if @desistiu && @tentativa == PasseioDoExemplo::TENTATIVAS_DA_ESPERA
    render :espera
  end
end
