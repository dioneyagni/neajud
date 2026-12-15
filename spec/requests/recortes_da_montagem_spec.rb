require "rails_helper"
require_relative "../support/montagem_com_pdf"

RSpec.describe "Áreas da montagem", type: :request do
  include MontagemComPdf

  let(:montagem) { montagem_com_pdf }
  let(:area) { { x: 0.0, y: 0.0, largura: 0.5, altura: 1.0 } }

  after { apagar_montagem(montagem) }

  it "opens the marking page over the montagem's preview" do
    get new_arquivo_recorte_path(montagem)
    expect(response.body).to include("Marcar áreas da montagem", "data-controller=\"recorte\"")
  end

  it "sends back to the montagem when its PDF is not ready" do
    montagem.update!(pdf_estado: "falhou")
    get new_arquivo_recorte_path(montagem)
    expect(response).to redirect_to(arquivo_path(montagem))
  end

  it "answers 404 for a montagem that is not a .cdr" do
    ai = create(:arquivo, extension: "ai", category: "complemento")
    get new_arquivo_recorte_path(ai)
    expect(response).to have_http_status(:not_found)
  end

  it "makes one photo per marked area, which joins the pendências list" do
    expect { post arquivo_recortes_path(montagem), params: { areas: [ area, area.merge(x: 0.5) ].to_json } }.to change(RecorteDaMontagem, :count).by(2)
    expect(response).to redirect_to(pendencias_path)
    expect(montagem.recortes.map(&:estado)).to eq(%w[pronta pronta])
    expect(FotosPendentes.call(Arquivo.all).total).to eq(2)
  end

  it "refuses an empty or malformed list without making anything" do
    [ "[]", "not json", [ { x: "abc" } ].to_json, [ { x: 0.9, y: 0, largura: 0.5, altura: 0.5 } ].to_json ].each do |areas|
      post arquivo_recortes_path(montagem), params: { areas: areas }
      expect(response).to redirect_to(new_arquivo_recorte_path(montagem))
    end
    expect(RecorteDaMontagem.count).to eq(0)
  end

  it "asks again for an area that failed" do
    recorte = montagem.recortes.create!(area.merge(estado: "falhou"))
    post repetir_arquivo_recorte_path(montagem, recorte)
    expect(recorte.reload.estado).to eq("pronta")
  end

  it "shows 'Marcar áreas' for a montagem that does not extract, and the retry for a failed area" do
    montagem.update!(extracao_estado: "sem_fotos")
    montagem.recortes.create!(area.merge(estado: "falhou"))
    get pendencias_path
    expect(response.body).to include("Marcar áreas", "Tentar de novo")
  end
end
