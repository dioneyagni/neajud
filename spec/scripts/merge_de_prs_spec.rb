require "rails_helper"
require_relative "../support/comando_falso"
require_relative "../support/pr_falso"

# bin/merge-pr (01/12/2026): only green PRs, in order, never forcing a delete.
RSpec.describe MergeDePrs do
  include PrFalso

  let(:saida) { StringIO.new }

  def merge(comando, numeros = %w[7], **opcoes)
    described_class.new(numeros, comando: comando, exigidos: PrFalso::JOBS, saida: saida, **opcoes).rodar
  end

  it "merges the checked commit, deletes the branches and syncs main" do
    comando = ComandoFalso.new("gh pr view 7" => pr_json(7), "gh pr view 8" => pr_json(8))
    expect(merge(comando, %w[7 8])).to be(true)
    expect(comando.rodados.grep(/pr merge/)).to eq([ "gh pr merge 7 --merge --match-head-commit abc7", "gh pr merge 8 --merge --match-head-commit abc8" ])
    expect(comando.rodados).to include("gh api -X DELETE repos/{owner}/{repo}/git/refs/heads/add/pr-7",
                                       "git checkout main", "git pull --ff-only --prune", "git branch -d add/pr-8")
    expect(comando.rodados.grep(/ -D |--force|--delete-branch/)).to be_empty # gh would force-delete the local branch
  end

  it "refuses a PR that isn't ready, without merging" do
    [ [ { checks: { "test" => "SUCCESS" } }, "missing: e2e" ], [ { checks: { "test" => "SUCCESS", "e2e" => "FAILURE" } }, "not green" ],
      [ { state: "MERGED" }, "is MERGED" ], [ { isDraft: true }, "draft" ],
      [ { baseRefName: "add/outra" }, "targets" ], [ { mergeable: "CONFLICTING" }, "conflicts" ] ].each do |campos, motivo|
      comando = ComandoFalso.new("gh pr view" => pr_json(**campos))
      expect(merge(comando)).to be(false), motivo
      expect(saida.string).to include(motivo)
      expect(comando.rodados.grep(/pr merge|checkout/)).to be_empty, motivo
    end
  end

  it "stops at the first refusal but syncs what it merged" do
    comando = ComandoFalso.new("gh pr view 7" => pr_json(7), "gh pr view 8" => pr_json(8, state: "CLOSED"))
    expect(merge(comando, %w[7 8 9])).to be(false)
    expect(comando.rodados).to include("git checkout main")
    expect(comando.rodados.grep(/view 9/)).to be_empty
  end

  it "does nothing with uncommitted changes" do
    comando = ComandoFalso.new("git status" => " M app/x.rb\n")
    expect(merge(comando)).to be(false)
    expect(comando.rodados.size).to eq(1)
  end

  it "keeps a branch another PR is based on, and a local one git won't delete" do
    comando = ComandoFalso.new("gh pr view" => pr_json, "gh pr list" => "9\n", "git branch -d" => [ "not fully merged", false ])
    expect(merge(comando)).to be(true)
    expect(comando.rodados.grep(/DELETE/)).to be_empty
    expect(saida.string).to include("PR 9 is based on it", "kept local add/pr-7")
  end

  it "waits for the checks when asked to" do
    comando = ComandoFalso.new("gh pr view" => pr_json)
    merge(comando, esperar: true)
    expect(comando.rodados).to include("gh pr checks 7 --watch --interval 30")
  end
end
