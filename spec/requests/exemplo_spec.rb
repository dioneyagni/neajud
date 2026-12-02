require "rails_helper"

# Primeiros passos 3/6 (decided 26/11/2026, Q3a): the sample data is marked,
# each person shows or hides it, only the dono erases it, a cliente final
# never sees it.
RSpec.describe "Dados de exemplo", type: :request do
  let!(:real) { create(:client, name: "Cliente Real") }
  let!(:amostra) { create(:client, name: "Cliente Exemplo", exemplo: true) }

  it "shows the sample and the banner by default" do
    get clients_path
    expect(response.body).to include("Cliente Exemplo", "Você está vendo dados de exemplo")
  end

  it "hides the sample for the person who asks, and offers to show it again" do
    patch exemplo_path(mostrar: 0)
    get clients_path
    expect(response.body).to include("Cliente Real", "O exemplo está oculto")
    expect(response.body).not_to include("Cliente Exemplo")
    patch exemplo_path(mostrar: 1)
    expect(@usuario_logado.reload.mostra_exemplo).to be(true)
  end

  it "has no banner without sample data" do
    amostra.update!(exemplo: false)
    get clients_path
    expect(response.body).not_to include("banner-exemplo")
  end

  it "lets the dono erase the sample into the Lixeira, leaving the real data" do
    delete exemplo_path
    expect([ amostra.reload.excluido?, real.reload.excluido? ]).to eq([ true, false ])
    expect(ExemploDaEmpresa.existe?).to be(false)
  end

  it "refuses erasing to someone who is not the dono" do
    entrar_com_funcao(niveis: { "pedidos" => 3 })
    delete exemplo_path
    expect([ response.status, amostra.reload.excluido? ]).to eq([ 403, false ])
  end
end
