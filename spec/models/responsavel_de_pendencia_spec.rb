require "rails_helper"

# Etapa 2.13 (2/3): área > função > pessoa.
RSpec.describe ResponsavelDePendencia do
  let(:atendimento) { create(:funcao, nome: "Atendimento") }
  let(:ana) { create(:vinculo, funcao: atendimento).user }

  it "accepts an área with only a função, or with a person of it" do
    expect(described_class.new(area: "preco", funcao: atendimento)).to be_valid
    expect(described_class.new(area: "preco", funcao: atendimento, user: ana)).to be_valid
  end

  it "refuses an unknown área, a repeated one and a person of another função" do
    outro = create(:vinculo, funcao: create(:funcao)).user
    described_class.create!(area: "preco", funcao: atendimento)

    expect(described_class.new(area: "outra", funcao: atendimento)).not_to be_valid
    expect(described_class.new(area: "preco", funcao: atendimento)).not_to be_valid
    linha = described_class.new(area: "cliente", funcao: atendimento, user: outro)
    expect(linha).not_to be_valid
    expect(linha.errors[:user].join).to match(/not an active Atendimento/)
  end

  it "refuses a person without a função" do
    linha = described_class.new(area: "cliente", user: ana)

    expect(linha).not_to be_valid
    expect(linha.errors[:user].join).to include("choose a função")
  end

  it "stops counting the person when she is deactivated or changes função, leaving the função" do
    linha = described_class.create!(area: "preco", funcao: atendimento, user: ana)
    expect(linha.pessoa).to eq(ana)

    ana.vinculo.update!(funcao: create(:funcao))
    expect(linha.reload.pessoa).to be_nil
  end

  it "points at the função and the person by uuid" do
    linha = described_class.new(area: "preco", funcao_uuid: atendimento.uuid, user_uuid: ana.uuid)

    expect([ linha.funcao, linha.user ]).to eq([ atendimento, ana ])
  end
end
