# The part of a failed GitHub Actions job log worth reading: the E2E or RSpec
# failures, else the lines before the error — and whether it was the network
# (apt-get on PR #235, 01/12/2026), which a rerun solves.
#
#   LogDoJob.new(log_text).trecho
class LogDoJob
  REDE = /Failed to fetch|Connection failed|Could not resolve|Temporary failure|Connection (timed out|reset)|ETIMEDOUT|ECONNRESET|EAI_AGAIN|50[234] (Server Error|Bad Gateway|Service Unavailable|Gateway Time)/i
  LINHAS_ANTES_DO_ERRO = 20
  LINHAS_DE_FALHAS = 40

  def initialize(texto)
    @linhas = texto.scrub.lines.map { |l| limpar(l) }
  end

  def trecho
    (falhas_do_e2e || falhas_do_rspec || antes_do_erro).first(LINHAS_DE_FALHAS)
  end

  # Only without test failures: a spec's own log may mention a connection.
  def falha_de_rede?
    !falhas_do_e2e && !falhas_do_rspec && antes_do_erro.any? { |l| l.match?(REDE) }
  end

  private

  # Actions prefixes every line with a timestamp; test output carries colors.
  def limpar(linha)
    linha.delete_prefix("﻿").sub(/\A\d{4}-\d\d-\d\dT[\d:.]+Z ?/, "").gsub(/\e\[[\d;]*m/, "").rstrip
  end

  # e2e/support/runner.js: "  FAIL  name" followed by the message.
  def falhas_do_e2e
    achadas = @linhas.each_index.select { |i| @linhas[i].match?(/\A\s+FAIL\s{2}|\AFatal:|Failed specs:/) }
    return if achadas.empty?

    achadas.flat_map { |i| [ i, (i + 1 if @linhas[i].include?("FAIL  ")) ] }.compact.uniq.filter_map { |i| @linhas[i] }
  end

  def falhas_do_rspec
    inicio = @linhas.index { |l| l.match?(/\A(Failures:|An error occurred while loading)/) }
    return unless inicio

    fim = @linhas.index { |l| l.match?(/\A\d+ examples?, \d+ failures?/) } || (inicio + LINHAS_DE_FALHAS)
    resumo = @linhas.grep(/\Arspec \.|\A\d+ examples?, \d+ failures?/)
    corpo = @linhas[inicio..fim].reject { |l| l.empty? || l.include?("/gems/") }
    corpo.first([ LINHAS_DE_FALHAS - resumo.size, 10 ].max) + resumo
  end

  def antes_do_erro
    erro = @linhas.index { |l| l.start_with?("##[error]") } || (@linhas.size - 1)
    @linhas[[ erro - LINHAS_ANTES_DO_ERRO, 0 ].max..erro].to_a.reject(&:empty?)
  end
end
