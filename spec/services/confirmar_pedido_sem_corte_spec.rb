require "rails_helper"
require_relative "../support/etiquetas_dtf"

RSpec.describe ConfirmarPedidoSemCorte do
  it "confirms a DTF draft writing its fit and prices" do
    Empresa.atual || create(:empresa)
    client = create(:client, preco_metro_dtf: 100)
    etiqueta = criar_etiqueta_dtf(client: client, tamanhos: { "P" => [ 591, 177 ] })
    pedido = create(:pedido, client: client, tipo: "dtf", entrega: "rolo")
    create(:item_pedido, pedido: pedido, arquivo: etiqueta.arquivos.first).grades.create!(tamanho_nome: "P", quantidade: 40)

    expect(described_class.call(pedido).reload.status).to eq("confirmado")
    expect(pedido.itens_pedido.first.grades.first.encaixe_dtf).to be_present
  end
end
