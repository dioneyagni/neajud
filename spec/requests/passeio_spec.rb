require "rails_helper"

# Primeiros passos 5/6b (03/12/2026): the tour over the sample data. The
# sample is made by the job (never in the request); the layout draws the
# balloon from ?passeio=N, skipping the pages the person may not open.
RSpec.describe "Passeio do exemplo", type: :request do
  include ActiveJob::TestHelper

  def html = Nokogiri::HTML(response.body)

  before do
    Funcao.criar_padrao!
    @adaptador = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
  end

  after { ActiveJob::Base.queue_adapter = @adaptador }

  describe "starting (POST /passeio)" do
    it "makes the sample in the job when there is none, and shows the sample to the person" do
      user = entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      user.update!(mostra_exemplo: false)
      expect { post passeio_path }.to have_enqueued_job(CriarExemploJob)
      expect([ response, user.reload.mostra_exemplo ]).to match([ redirect_to(passeio_path(passo: 1)), true ])
    end

    it "does not make a second sample when one exists" do
      entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      create(:client, exemplo: true)
      expect { post passeio_path }.not_to have_enqueued_job(CriarExemploJob)
    end

    it "refuses when the factory produces nothing the sample builds" do
      entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      allow(OQueProduzimos).to receive(:atual).and_return(OQueProduzimos.new([]))
      expect { post passeio_path }.not_to have_enqueued_job(CriarExemploJob)
      expect(response).to redirect_to(boas_vindas_path)
    end
  end

  describe "walking (GET /passeio)" do
    it "waits for the sample, polling, then gives up with a retry" do
      entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      get passeio_path(passo: 1)
      expect(html.at_css("meta[http-equiv=refresh]")["content"]).to include("tentativa=1")
      get passeio_path(passo: 1, tentativa: PasseioDoExemplo::TENTATIVAS_DA_ESPERA)
      expect([ html.at_css("meta[http-equiv=refresh]"), response.body ]).to match([ nil, include("Tentar de novo") ])
    end

    it "sends to the page of the step, with the balloon there" do
      entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      create(:client, exemplo: true)
      get passeio_path(passo: 1)
      expect(response).to redirect_to(clients_path(passeio: 1))
      follow_redirect!
      expect(html.at_css("[data-balao-passeio='1']").text).to include("Passo 1 de 4")
    end

    it "has no balloon outside the tour, and ends with Terminar on the last step" do
      entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      get painel_path
      expect(html.at_css("[data-balao-passeio]")).to be_nil
      get painel_path(passeio: 4)
      expect(html.at_css("[data-balao-proximo]").text).to eq("Terminar")
    end

    it "skips the steps the person may not open" do
      entrar_com_funcao(niveis: { "pedidos" => 1 })
      create(:client, exemplo: true)
      get passeio_path(passo: 1)
      expect(response).to redirect_to(painel_path(passeio: 1))
    end
  end
end
