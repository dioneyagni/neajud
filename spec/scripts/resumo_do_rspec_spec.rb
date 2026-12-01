require "rails_helper"

# bin/testar (01/12/2026): totals and failures instead of the whole run.
RSpec.describe ResumoDoRspec do
  let(:resumo) { { "example_count" => 2, "failure_count" => 0, "pending_count" => 0, "duration" => 1.234, "errors_outside_of_examples_count" => 0 } }

  def falha(numero)
    { "id" => "./spec/a_spec.rb[1:#{numero}]", "full_description" => "A fails #{numero}", "status" => "failed",
      "exception" => { "class" => "RuntimeError", "message" => "expected 1\n     got 2",
                       "backtrace" => [ "/gems/rspec.rb:1", "/app/spec/a_spec.rb:4:in 'block'" ] } }
  end

  it "prints only the totals when everything passed" do
    expect(described_class.new({ "summary" => resumo }).texto).to eq("2 examples, 0 failures (1.2s)")
  end

  it "prints where, what and the message of a failure, with the project's line" do
    relatorio = { "summary" => resumo.merge("failure_count" => 1, "pending_count" => 1),
                  "examples" => [ { "status" => "passed", "full_description" => "A passes" }, falha(1) ] }
    texto = described_class.new(relatorio, raiz: "/app").texto
    expect(texto).to include("FAIL ./spec/a_spec.rb[1:1] — A fails 1", "RuntimeError", "got 2", "at spec/a_spec.rb:4", "2 examples, 1 failures, 1 pending")
    expect(texto).not_to include("A passes", "/gems/") # passing examples and gem frames are the noise it removes
  end

  it "details the first failures and only lists the rest" do
    relatorio = { "summary" => resumo, "examples" => (1..17).map { |n| falha(n) } }
    texto = described_class.new(relatorio).texto
    expect(texto.scan("RuntimeError").size).to eq(15)
    expect(texto).to include("Also failed:\n  ./spec/a_spec.rb[1:16]\n  ./spec/a_spec.rb[1:17]")
  end

  it "shows the load error of a file that reports no example" do
    relatorio = { "summary" => resumo.merge("errors_outside_of_examples_count" => 1), "messages" => [ "An error occurred while loading ./spec/b_spec.rb" ] }
    expect(described_class.new(relatorio).texto).to include("loading ./spec/b_spec.rb", "1 errors outside examples")
  end

  it "totals alone are available to a caller" do
    expect(described_class.new({ "summary" => resumo }).totais).to eq("2 examples, 0 failures (1.2s)")
  end
end
