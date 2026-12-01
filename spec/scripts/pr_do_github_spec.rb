require "rails_helper"
require_relative "../support/comando_falso"
require_relative "../support/pr_falso"

# The checks bin/ci-status and bin/merge-pr judge (01/12/2026).
RSpec.describe PrDoGithub do
  include PrFalso

  def pr(**opcoes)
    described_class.ler("7", comando: ComandoFalso.new("gh pr view 7" => pr_json(**opcoes)), exigidos: PrFalso::JOBS)
  end

  it "reads the PR gh reports" do
    lido = pr
    expect([ lido.numero, lido.titulo, lido.estado, lido.base, lido.branch, lido.commit ]).to eq([ 7, "feat: 7", "OPEN", "main", "add/pr-7", "abc7" ])
    expect([ lido.rascunho?, lido.de_fork?, lido.conflito?, lido.verde? ]).to eq([ false, false, false, true ])
  end

  it "is not green with a failed, running, skipped or missing job" do
    [ { "test" => "SUCCESS", "e2e" => "FAILURE" }, { "test" => "SUCCESS", "e2e" => nil },
      { "test" => "SUCCESS", "e2e" => "SKIPPED" }, { "test" => "SUCCESS" }, {} ].each do |checks|
      expect(pr(checks: checks).verde?).to be(false), checks.inspect
    end
  end

  it "counts failed, pending and missing jobs by name" do
    lido = pr(checks: { "lint" => "FAILURE", "test" => nil })
    expect(lido.contagem).to eq("0 passed, 1 failed (lint), 1 pending (test), missing: e2e")
    expect([ lido.falhos.map(&:nome), lido.pendentes.map(&:nome), lido.ausentes ]).to eq([ %w[lint], %w[test], %w[e2e] ])
    expect([ lido.falhos.first.run_id, lido.checks.first.job_id ]).to eq([ "100", "lint".sum.to_s ])
  end

  it "judges only the newest run of each job, queued or finished" do
    execucao = lambda do |nome, job, fim|
      { "name" => nome, "status" => fim ? "COMPLETED" : "QUEUED", "conclusion" => fim.to_s,
        "detailsUrl" => "https://github.com/o/r/actions/runs/#{job}/job/#{job}" }
    end
    rerodado = [ execucao.call("test", 20, "SUCCESS"), execucao.call("test", 10, "FAILURE"), execucao.call("e2e", 11, "SUCCESS") ]
    expect(pr(statusCheckRollup: rerodado).contagem).to eq("2 passed")
    na_fila = rerodado + [ execucao.call("e2e", 21, nil) ]
    expect(pr(statusCheckRollup: na_fila).contagem).to eq("1 passed, 1 pending (e2e)")
  end

  it "reads an external status, which has only a state" do
    lido = pr(statusCheckRollup: [ { "context" => "deploy", "state" => "PENDING" } ])
    expect(lido.pendentes.map(&:nome)).to eq(%w[deploy])
  end

  it "requires the jobs of the CI workflow" do
    expect(described_class.jobs_do_ci).to include("test", "e2e", "lint", "check_residues")
  end

  it "refuses a number that isn't one, and reports gh's error" do
    expect { described_class.ler("x", comando: ComandoFalso.new, exigidos: []) }.to raise_error(described_class::Erro, /"x"/)
    comando = ComandoFalso.new("gh" => [ "not found", false ])
    expect { described_class.ler("9", comando: comando, exigidos: []) }.to raise_error(described_class::Erro, /9 failed: not found/)
  end
end
