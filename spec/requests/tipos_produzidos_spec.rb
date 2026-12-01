require "rails_helper"

# Primeiros passos 2/6b (decided 20/11/2026, Q1a; canvas "Primeiros passos",
# 12): "O que produzimos" in Parâmetros, and what a kind turned off takes
# away — menus, kinds of arte, Parameters, rhythms, machines — without
# deleting a thing.
RSpec.describe "O que produzimos", type: :request do
  def html = Nokogiri::HTML(response.body)
  def empresa = Empresa.atual.reload

  def ligar(tipo, ligado)
    patch parametros_producao_path, params: { tipo: tipo, ligado: ligado ? "1" : "0" }
  end

  def pedido_aberto_de(tipo_da_arte)
    arquivo = create(:arquivo, arte: Arte.create!(tipo: tipo_da_arte), client: create(:client))
    create(:item_pedido, arquivo: arquivo, pedido: create(:pedido, tipo: Pedido.tipo_para(arquivo.arte)))
  end

  describe "the switches" do
    it "shows one per kind, the open pedidos and 'desligado'" do
      empresa.update!(tipos_produzidos: %w[calcado dtf])
      pedido_aberto_de("dtf")
      get edit_parametros_path
      expect(html.css(".producao-tipos li").to_h { |li| [ li["data-tipo"], li.at_css(".producao-situacao").text ] })
        .to eq("calcado" => "0 pedidos abertos", "dtf" => "1 pedido aberto", "corrida" => "desligado", "cor_lisa" => "desligado", "dublagem" => "desligado")
    end

    it "turns a kind on and off, keeping the order of the wizard" do
      empresa.update!(tipos_produzidos: %w[dtf])
      ligar("calcado", true)
      ligar("dtf", false)
      expect([ response, empresa.tipos_produzidos ]).to match([ redirect_to(edit_parametros_path), %w[calcado] ])
    end

    it "refuses turning off a kind with pedidos open, naming them on its row, and leaves it on" do
      empresa.update!(tipos_produzidos: %w[calcado corrida])
      pedido_aberto_de("corrida")
      ligar("corrida", false)
      follow_redirect!
      expect([ empresa.tipos_produzidos, html.at_css("[data-tipo='corrida'] .producao-recusa").text ])
        .to match([ %w[calcado corrida], /Não dá para desligar Tecido em corrida: 1 pedido aberto \(#\h{8}\)\. Entregue ou mande para a Lixeira antes\./ ])
    end

    it "refuses turning off the last kind" do
      empresa.update!(tipos_produzidos: %w[dtf])
      ligar("dtf", false)
      follow_redirect!
      expect([ empresa.tipos_produzidos, html.at_css("[data-tipo='dtf'] .producao-recusa").text ]).to eq([ %w[dtf], "Marque pelo menos uma coisa que vocês produzem" ])
    end

    it "refuses a kind that doesn't exist" do
      ligar("tinta", true)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "treats a factory that never answered as producing everything: turning one off keeps the others" do
      ligar("dublagem", false)
      expect(empresa.tipos_produzidos).to eq(%w[calcado dtf corrida cor_lisa])
    end
  end

  describe "the wizard" do
    it "can't turn off, either, a kind with pedidos open" do
      pedido_aberto_de("dtf")
      patch passo_do_assistente_path("produz"), params: { assistente: { tipos: %w[calcado] } }
      expect([ response.status, html.at_css(".assistente-erros").text, empresa.tipos_produzidos ]).to match([ 422, /Não dá para desligar DTF/, nil ])
    end
  end

  describe "what a kind turned off takes away" do
    before { empresa.update!(tipos_produzidos: %w[dtf]) }

    it "leaves the menu, and the Parameters keep only the DTF's" do
      get edit_parametros_path
      expect([ html.css("header nav a").map(&:text).grep(/Moldes|Pecas|Modelos|Cores/), html.css("fieldset legend").map(&:text) ]).to eq([ [], [ "DTF film" ] ])
      expect(html.at_css("#empresa_largura_papel_mm")).to be_nil
    end

    it "keeps the Parameters of a kind that comes back" do
      ligar("corrida", true)
      get edit_parametros_path
      expect(html.css("fieldset legend").map(&:text)).to eq([ "DTF film", "Tecido (estampa corrida e cor lisa)" ])
    end

    it "offers only its kinds in the upload and the gallery" do
      get arquivos_path
      expect([ html.css("select[data-upload-target='tipo'] option").map(&:text), html.css(".galeria-tipos a").map(&:text) ]).to eq([ [ "Etiqueta DTF" ], [ "All", "Etiqueta DTF" ] ])
    end

    it "gives the rhythms and the machines only its stages and trabalhos" do
      get edit_parametros_ritmos_path
      expect(html.css("tr.ritmo").map { |tr| tr["data-ritmo"] }).to eq(%w[dtf:impressao dtf:corte])
      get parametros_maquinas_path
      expect(html.css("table.maquinas-por-trabalho tr[data-trabalho]").map { |tr| tr["data-trabalho"] }).to eq(%w[impressao_dtf corte_dtf])
    end

    it "does not drop a kind's rhythm when the rhythms are saved" do
      RitmoProducao.create!(tipo: "calcado", etapa: "impressao", por_hora: 7)
      patch parametros_ritmos_path, params: { ritmos: { "dtf" => { "impressao" => { por_hora: "10" } } } }
      expect(RitmoProducao.find_by(tipo: "calcado", etapa: "impressao").por_hora).to eq(7)
    end

    it "refuses a new arte of a kind not produced, and a file without a kind takes the first produced" do
      arte = Arte.new(tipo: "calcado")
      expect([ arte.valid?, arte.errors[:tipo] ]).to eq([ false, [ "Calçado is turned off in Parâmetros › O que produzimos" ] ])
      expect(create(:arquivo).arte.tipo).to eq("dtf")
    end

    it "refuses a new item of an arte of a kind not produced" do
      arquivo = create(:arquivo, arte: Arte.create!(tipo: "dtf"), client: create(:client))
      empresa.update!(tipos_produzidos: %w[calcado])
      item = ItemPedido.new(pedido: create(:pedido), arquivo: arquivo)
      expect([ item.valid?, item.errors[:base].to_sentence ]).to match([ false, /Etiqueta DTF is turned off in Parâmetros › O que produzimos/ ])
    end
  end

  it "is the dono's only" do
    entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: Autorizacao::ACOES)
    ligar("dtf", false)
    expect(response).to have_http_status(:forbidden)
  end
end
