# bin/merge-pr: merges the PRs in the given order, each only with every CI job
# green, then updates main and deletes their branches. It stops at the first
# refusal. Run it only after the human said "merge" for those PRs.
#
#   MergeDePrs.new(%w[236 237], comando: ComandoExterno.new, exigidos: PrDoGithub.jobs_do_ci).rodar
class MergeDePrs
  class Recusa < StandardError; end

  def initialize(numeros, comando:, exigidos:, saida: $stdout, esperar: false)
    @numeros = numeros
    @comando = comando
    @exigidos = exigidos
    @saida = saida
    @esperar = esperar
    @mergeados = []
  end

  def rodar
    exigir_arvore_limpa
    @numeros.each { |numero| mergear(numero) }
    true
  rescue Recusa, PrDoGithub::Erro => e
    @saida.puts "STOPPED: #{e.message}"
    false
  ensure
    sincronizar if @mergeados.any?
  end

  private

  # Switching to main would carry uncommitted changes along.
  def exigir_arvore_limpa
    sujo = exigir("git", "status", "--porcelain", "--untracked-files=no").strip
    raise Recusa, "uncommitted changes, commit or stash them first:\n#{sujo}" unless sujo.empty?
  end

  def mergear(numero)
    @comando.rodar("gh", "pr", "checks", numero.to_s, "--watch", "--interval", "30") if @esperar
    pr = PrDoGithub.ler(numero, comando: @comando, exigidos: @exigidos)
    motivo = recusa(pr)
    raise Recusa, "##{pr.numero} #{motivo}" if motivo

    # --match-head-commit: only the commit whose checks were just read.
    exigir("gh", "pr", "merge", pr.numero.to_s, "--merge", "--match-head-commit", pr.commit)
    @mergeados << pr
    @saida.puts "merged ##{pr.numero} #{pr.titulo} (#{pr.contagem})"
    apagar_no_github(pr)
  end

  def recusa(pr)
    return "is #{pr.estado}, expected OPEN" unless pr.estado == "OPEN"
    return "is a draft" if pr.rascunho?
    return "targets #{pr.base.inspect}, expected \"main\"" unless pr.base == "main"
    return "conflicts with main" if pr.conflito?

    "is not green: #{pr.contagem}" unless pr.verde?
  end

  # Deleting a branch closes the PRs stacked on it, so those keep it. Not
  # `gh pr merge --delete-branch`: it force-deletes the local branch too.
  def apagar_no_github(pr)
    return if pr.de_fork?

    empilhados = exigir("gh", "pr", "list", "--base", pr.branch, "--state", "open", "--json", "number", "--jq", ".[].number").split
    return @saida.puts("kept #{pr.branch}: PR #{empilhados.join(", ")} is based on it") if empilhados.any?

    resultado = @comando.rodar("gh", "api", "-X", "DELETE", "repos/{owner}/{repo}/git/refs/heads/#{pr.branch}")
    apagada = resultado.ok || resultado.saida.include?("Reference does not exist")
    @saida.puts(apagada ? "deleted #{pr.branch} on GitHub" : "could not delete #{pr.branch} on GitHub: #{resultado.saida.strip}")
  end

  def sincronizar
    exigir("git", "checkout", "main")
    exigir("git", "pull", "--ff-only", "--prune")
    @mergeados.each { |pr| apagar_local(pr.branch) }
    @saida.puts "main: #{exigir("git", "log", "--oneline", "-1").strip}"
  rescue Recusa => e
    @saida.puts "merged, but main was not synced: #{e.message}"
  end

  # Lowercase -d: git refuses a branch with commits that never reached main.
  def apagar_local(branch)
    return unless @comando.rodar("git", "rev-parse", "--verify", "--quiet", "refs/heads/#{branch}").ok

    resultado = @comando.rodar("git", "branch", "-d", branch)
    @saida.puts(resultado.ok ? "deleted local #{branch}" : "kept local #{branch}: #{resultado.saida.strip}")
  end

  def exigir(*args)
    resultado = @comando.rodar(*args)
    raise Recusa, "`#{args.join(" ")}` failed: #{resultado.saida.strip}" unless resultado.ok

    resultado.saida
  end
end
