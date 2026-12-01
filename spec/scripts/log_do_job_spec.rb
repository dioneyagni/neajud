require "rails_helper"

# The lines of a failed job's log that bin/ci-status shows.
RSpec.describe LogDoJob do
  def log(*linhas)
    described_class.new(linhas.map { |l| "2026-12-01T14:00:00.123Z #{l}\n" }.join)
  end

  it "takes the E2E failures, even if a spec mentioned the network" do
    lido = log("  PASS  opens", "\e[31m  FAIL  saves\e[0m", "        Connection failed", "Failed specs: pedidos", "##[error]exit 1")
    expect(lido.trecho).to eq([ "  FAIL  saves", "        Connection failed", "Failed specs: pedidos" ])
    expect(lido.falha_de_rede?).to be(false)
  end

  it "takes RSpec's failures and totals, without gem frames" do
    lido = log("Arte", "Failures:", "", "  1) Arte saves", "     # /gems/x.rb", "9 examples, 1 failure", "rspec ./spec/a_spec.rb:3", "##[error]exit 1")
    expect(lido.trecho).to include("  1) Arte saves", "9 examples, 1 failure", "rspec ./spec/a_spec.rb:3")
    expect(lido.trecho).not_to include("Arte", "     # /gems/x.rb") # the passing run and gem frames are noise
  end

  it "otherwise shows the lines up to the error" do
    lido = log(*(1..30).map { |n| "line #{n}" }, "##[error]exit 1", "after")
    expect(lido.trecho.first).to eq("line 11")
    expect(lido.trecho.last).to eq("##[error]exit 1")
    expect(lido.falha_de_rede?).to be(false)
  end

  it "recognizes a network error" do
    expect(log("Could not resolve host: rubygems.org", "##[error]exit 1").falha_de_rede?).to be(true)
  end
end
