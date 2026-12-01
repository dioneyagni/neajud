require "json"
require "yaml"

# One pull request as gh reports it, and its checks — shared by bin/ci-status
# and bin/merge-pr. `exigidos` are the CI's jobs: one that never ran is not
# a pass.
#
#   PrDoGithub.ler(233, comando: ComandoExterno.new, exigidos: PrDoGithub.jobs_do_ci).verde?
class PrDoGithub
  class Erro < StandardError; end

  CAMPOS = "number,title,state,isDraft,baseRefName,headRefName,headRefOid,isCrossRepository,mergeable,statusCheckRollup"
  Check = Struct.new(:nome, :situacao, :url) do
    def job_id = url.to_s[%r{/job/(\d+)}, 1]
    def run_id = url.to_s[%r{/runs/(\d+)}, 1]
  end

  def self.jobs_do_ci(arquivo = File.expand_path("../.github/workflows/ci.yml", __dir__))
    YAML.safe_load_file(arquivo, aliases: true).fetch("jobs").keys
  end

  def self.ler(numero, comando:, exigidos:)
    raise Erro, "PR number expected (digits), got #{numero.inspect}" unless numero.to_s.match?(/\A\d+\z/)

    resultado = comando.rodar("gh", "pr", "view", numero.to_s, "--json", CAMPOS)
    raise Erro, "gh pr view #{numero} failed: #{resultado.saida.strip}" unless resultado.ok

    new(JSON.parse(resultado.saida), exigidos: exigidos)
  end

  def initialize(dados, exigidos:)
    @dados = dados
    @exigidos = exigidos
  end

  def numero = @dados.fetch("number")
  def titulo = @dados.fetch("title")
  def estado = @dados.fetch("state")
  def rascunho? = @dados["isDraft"]
  def base = @dados.fetch("baseRefName")
  def branch = @dados.fetch("headRefName")
  def commit = @dados.fetch("headRefOid")
  def de_fork? = @dados["isCrossRepository"]
  def conflito? = @dados["mergeable"] == "CONFLICTING"

  # Only each job's newest run: a commit with two CI runs (PR #236,
  # 01/12/2026) listed every job twice, and an old failure would have refused
  # the merge. Job ids grow, while a queued run has no start time yet.
  def checks
    @checks ||= Array(@dados["statusCheckRollup"]).map { |c| check(c) }
      .group_by(&:nome).map { |_, execucoes| execucoes.max_by { |c| c.job_id.to_i } }
  end

  def falhos = checks.select { |c| c.situacao == :falhou }
  def pendentes = checks.select { |c| c.situacao == :pendente }
  def ausentes = @exigidos - checks.map(&:nome)
  def verde? = checks.any? && ausentes.empty? && checks.all? { |c| c.situacao == :passou }

  # "5 passed, 1 failed (e2e), 0 pending"
  def contagem
    partes = [ "#{checks.count { |c| c.situacao == :passou }} passed" ]
    { "failed" => falhos, "pending" => pendentes }.each do |rotulo, lista|
      partes << "#{lista.size} #{rotulo} (#{lista.map(&:nome).join(", ")})" if lista.any?
    end
    partes << "missing: #{ausentes.join(", ")}" if ausentes.any?
    partes.join(", ")
  end

  private

  # A check run has status + conclusion; an external status only has state.
  # Anything finished that isn't SUCCESS (skipped, cancelled) is a failure.
  def check(dados)
    fim = dados.key?("state") ? dados["state"] : (dados["conclusion"] if dados["status"] == "COMPLETED")
    situacao = case fim
    when "SUCCESS" then :passou
    when nil, "", "PENDING", "EXPECTED" then :pendente
    else :falhou
    end
    Check.new(dados["name"] || dados["context"], situacao, dados["detailsUrl"] || dados["targetUrl"])
  end
end
