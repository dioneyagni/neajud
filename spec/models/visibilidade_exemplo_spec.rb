require "rails_helper"

# Primeiros passos 3/6: hiding sample data goes through Visibilidade.
RSpec.describe Visibilidade, "dados de exemplo" do
  let!(:real) { create(:client, name: "Real") }
  let!(:amostra) { create(:client, name: "Amostra", exemplo: true) }

  it "shows the sample to the team by default" do
    expect(described_class.new(nil).escopo(Client)).to include(real, amostra)
  end

  it "hides the sample from the team that chose to" do
    expect(described_class.new(nil, mostra_exemplo: false).escopo(Client)).to contain_exactly(real)
  end

  it "never shows the sample to a cliente final" do
    cliente = create(:client, exemplo: true)
    expect(described_class.new(cliente).escopo(Client)).to be_empty
  end

  it "hides a pedido's items with the pedido" do
    pedido = create(:pedido, client: amostra, exemplo: true)
    item = create(:item_pedido, pedido: pedido)
    expect(described_class.new(nil, mostra_exemplo: false).escopo(ItemPedido)).not_to include(item)
    expect(described_class.new(nil).escopo(ItemPedido)).to include(item)
  end
end
