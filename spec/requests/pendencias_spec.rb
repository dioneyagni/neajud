require "rails_helper"

RSpec.describe "Pendências", type: :request do
  it "lists the pending pedidos and filters by área" do
    pedido = create(:pedido, tipo: "dtf")

    get pendencias_path
    expect(response.body).to include("Pedido ##{pedido.uuid.first(8)}", "Pedido sem cliente")

    get pendencias_path(area: "preco")
    expect(response.body).to include("Nada pendente")
  end

  it "says nothing is pending when so" do
    get pendencias_path
    expect(response.body).to include("Nada pendente")
  end
end
