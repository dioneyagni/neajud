require "rails_helper"
require_relative "../support/comando_falso"

# bin/pre-commit (01/12/2026): one line per check, output only of failures.
RSpec.describe Verificacoes do
  let(:saida) { StringIO.new }
  let(:passos) { [ [ "rspec", "bin/testar" ], [ "rubocop", "bin/rubocop" ] ] }

  def rodar(comando)
    described_class.new(passos, comando: comando, saida: saida, relogio: -> { 0 }).rodar
  end

  it "shows each passing check in one line, with its last output line" do
    expect(rodar(ComandoFalso.new("bin/testar" => "noise\n9 examples, 0 failures\n"))).to be(true)
    expect(saida.string).to eq("ok   rspec (0s) — 9 examples, 0 failures\nok   rubocop (0s)\nAll checks passed.\n")
  end

  it "runs every check after a failure and shows the failed one's end" do
    muitas = (1..70).map { |n| "line #{n}\n" }.join
    comando = ComandoFalso.new("bin/testar" => [ muitas, false ])
    expect(rodar(comando)).to be(false)
    expect(comando.rodados).to eq(%w[bin/testar bin/rubocop])
    expect(saida.string).to include("FAIL rspec", "10 lines above", "     line 70", "Failed: rspec")
    expect(saida.string).not_to include("line 10\n") # only the last 60 lines are worth reading
  end
end
