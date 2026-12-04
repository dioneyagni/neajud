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

RSpec.describe "Responsáveis das pendências", type: :request do
  let(:atendimento) { create(:funcao, nome: "Atendimento", niveis: { "pedidos" => 1 }) }
  let(:ana) { create(:vinculo, funcao: atendimento).user }

  it "saves the função, then the person, and clears the person when the função changes" do
    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: atendimento.uuid, user_uuid: ana.uuid }
    linha = ResponsavelDePendencia.find_by!(area: "preco")
    expect([ linha.funcao, linha.user ]).to eq([ atendimento, ana ])

    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: create(:funcao).uuid, user_uuid: "" }
    expect(linha.reload.user).to be_nil

    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: "" }
    expect(linha.reload.funcao).to be_nil
  end

  it "refuses a person of another função, saying why, and an unknown área" do
    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: create(:funcao).uuid, user_uuid: ana.uuid }
    expect(flash[:alert]).to include("is not an active")
    expect(ResponsavelDePendencia.count).to eq(0)

    patch responsavel_da_pendencia_path("outra"), params: { funcao_uuid: atendimento.uuid }
    expect(response).to have_http_status(:not_found)
  end

  it "shows the block and the filters to who manages users, and Minhas lists theirs" do
    create(:pedido, tipo: "dtf")
    ResponsavelDePendencia.create!(area: "cliente", funcao: atendimento)
    get pendencias_path
    expect(response.body).to include("Responsáveis", "Sem responsável (0)")

    entrar_como(ana)
    get pendencias_path(ver: "minhas")
    expect(response.body).to include("Pedido sem cliente", "Você (Atendimento)")
    expect(response.body).not_to include("Responsáveis <span")
  end
end
