# bin/ci-status: a PR's checks in one line and, per failed job, the part of
# its log that explains it.
#
#   StatusDoCi.new(pr, comando: ComandoExterno.new).relatorio
class StatusDoCi
  def initialize(pr, comando:)
    @pr = pr
    @comando = comando
  end

  def relatorio
    [ "##{@pr.numero} #{@pr.titulo} [#{@pr.estado}]", @pr.contagem, *@pr.falhos.flat_map { |c| falha(c) } ].join("\n")
  end

  # 0 green, 1 something failed or never ran, 2 still running.
  def codigo
    return 0 if @pr.verde?

    @pr.falhos.empty? && @pr.pendentes.any? ? 2 : 1
  end

  private

  def falha(check)
    titulo = "\n--- #{check.nome} failed: #{check.url}"
    return [ titulo ] unless check.job_id

    # gh 2.45's `run view --log-failed` comes out empty; the API has the log.
    resultado = @comando.rodar("gh", "api", "repos/{owner}/{repo}/actions/jobs/#{check.job_id}/logs")
    return [ titulo, "could not read the log of job #{check.job_id}: #{resultado.saida.strip}" ] unless resultado.ok

    log = LogDoJob.new(resultado.saida)
    [ titulo, *rede(log, check), *log.trecho ]
  end

  def rede(log, check)
    return [] unless log.falha_de_rede?

    [ "NETWORK failure, not the code: gh run rerun #{check.run_id} --failed" ]
  end
end
