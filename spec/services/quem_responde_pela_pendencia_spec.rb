require "rails_helper"

RSpec.describe QuemRespondePelaPendencia do
  let(:atendimento) { create(:funcao, nome: "Atendimento") }
  let(:ana) { create(:vinculo, funcao: atendimento).user }
  let(:bia) { create(:vinculo, funcao: atendimento).user }

  def quem(usuario) = described_class.new(ResponsavelDePendencia.all, usuario)

  it "is sem responsável for an área with no função" do
    expect([ quem(ana).rotulo(:preco), quem(ana).responsavel?(:preco), quem(ana).minha?(:preco) ]).to eq([ "sem responsável", false, false ])
  end

  it "belongs to everyone of the função when no person is chosen" do
    ResponsavelDePendencia.create!(area: "preco", funcao: atendimento)

    expect([ quem(ana).rotulo(:preco), quem(ana).minha?(:preco), quem(bia).minha?(:preco) ]).to eq([ "Atendimento", true, true ])
    expect(quem(create(:vinculo, funcao: create(:funcao)).user).minha?(:preco)).to be(false)
  end

  it "belongs to the person alone when one is chosen" do
    ResponsavelDePendencia.create!(area: "preco", funcao: atendimento, user: ana)

    expect([ quem(ana).rotulo(:preco), quem(ana).minha?(:preco), quem(bia).minha?(:preco) ]).to eq([ ana.nome, true, false ])
  end

  it "ignores a função in the trash" do
    vazia = create(:funcao, nome: "Vazia")
    ResponsavelDePendencia.create!(area: "preco", funcao: vazia)
    vazia.excluir!(changed_by: "127.0.0.1")

    expect(quem(ana).responsavel?(:preco)).to be(false)
  end
end
