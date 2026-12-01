require "rails_helper"
require_relative "../support/comando_falso"
require_relative "../support/pr_falso"

# bin/ci-status (01/12/2026): why each failed job failed.
RSpec.describe StatusDoCi do
  include PrFalso

  def status(checks, log: "")
    comando = ComandoFalso.new("gh pr view" => pr_json(checks: checks), "gh api" => log)
    described_class.new(PrDoGithub.ler("7", comando: comando, exigidos: PrFalso::JOBS), comando: comando)
  end

  def log(*linhas)
    linhas.map { |l| "2026-12-01T14:00:00.123Z #{l}\n" }.join
  end

  it "is two lines and exit 0 when green" do
    verde = status({ "test" => "SUCCESS", "e2e" => "SUCCESS" })
    expect([ verde.relatorio, verde.codigo ]).to eq([ "#7 feat: 7 [OPEN]\n2 passed", 0 ])
  end

  it "exits 2 while running and 1 when a job failed or never ran" do
    expect(status({ "test" => "SUCCESS", "e2e" => nil }).codigo).to eq(2)
    expect(status({ "test" => "FAILURE", "e2e" => nil }).codigo).to eq(1)
    expect(status({ "test" => "SUCCESS" }).codigo).to eq(1)
  end

  it "says a failed apt-get is the network and how to rerun it" do
    texto = status({ "test" => "FAILURE" }, log: log("E: Failed to fetch https://x.deb  Connection failed", "##[error]exit 100")).relatorio
    expect(texto).to include("NETWORK failure", "gh run rerun 100 --failed", "E: Failed to fetch")
  end

  it "keeps the report when the log can't be read" do
    comando = ComandoFalso.new("gh pr view" => pr_json(checks: { "test" => "FAILURE" }), "gh api" => [ "HTTP 410", false ])
    pr = PrDoGithub.ler("7", comando: comando, exigidos: [])
    expect(described_class.new(pr, comando: comando).relatorio).to include("could not read the log", "HTTP 410")
  end
end
