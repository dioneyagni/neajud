require "rails_helper"

# Primeiros passos 6/6: each page tour opens by itself on the first visit,
# stays closed once seen, and the "?" (?tour=1) replays it.
RSpec.describe "Tours por página", type: :request do
  before { Funcao.criar_padrao! }

  let!(:user) { entrar_como(create(:vinculo, funcao: Funcao.dono).user) }

  def balao = Nokogiri::HTML(response.body).at_css("[data-balao-tour]")

  it "draws the tour opening by itself on a first visit, with the map's steps" do
    get painel_path
    passos = JSON.parse(balao["data-tour-passos-value"])
    expect([ balao["data-balao-tour"], balao["data-tour-abrir-value"], passos.size ]).to eq([ "painel", "true", MapaDoSistema.parte(:painel).tour.size ])
  end

  it "does not open by itself once seen, and the ? replays it" do
    user.viu_o_tour!(:painel)
    get painel_path
    expect(balao["data-tour-abrir-value"]).to eq("false")
    expect(response.body).to include('data-tour-ajuda="painel"')
    get painel_path(tour: 1)
    expect(balao["data-tour-abrir-value"]).to eq("true")
  end

  it "draws no tour on a page with none, and none inside the guided tour" do
    get lixeira_path
    expect(balao).to be_nil
    get painel_path(passeio: 1)
    expect(balao).to be_nil
  end

  # Regression (CI #247): pedidos.spec.js clicks the first .btn-primary of /pedidos; the hidden balloon comes before <main>.
  it "uses no .btn-primary or .btn-secondary, which E2E specs pick by position" do
    get pedidos_path
    expect(balao.css(".btn-primary, .btn-secondary")).to be_empty
  end

  it "stays off for the cliente final" do
    funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
    delete session_path
    entrar_como(create(:vinculo, user: create(:user), client: create(:client), funcao: funcao).user)
    get clients_path
    expect(response.body).not_to include("data-balao-tour")
  end

  describe "POST /tours" do
    it "marks the tour seen, and refuses a part with no tour" do
      post tours_path, params: { parte: "painel" }
      expect([ response.status, user.reload.tours_vistos ]).to eq([ 204, [ "painel" ] ])
      post tours_path, params: { parte: "empresa" }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
