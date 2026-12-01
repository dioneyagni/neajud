require "rails_helper"

RSpec.describe ComandoExterno do
  it "returns both outputs and whether the program succeeded" do
    resultado = described_class.new.rodar("sh", "-c", "echo out; echo err >&2; exit 1")
    expect([ resultado.saida, resultado.ok ]).to eq([ "out\nerr\n", false ])
  end

  it "reports a program that doesn't exist instead of raising" do
    resultado = described_class.new.rodar("neajud-nao-existe")
    expect(resultado.ok).to be(false)
    expect(resultado.saida).to include("neajud-nao-existe")
  end
end
