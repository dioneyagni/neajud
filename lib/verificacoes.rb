# bin/pre-commit: runs every check, one line each, the output only of what
# failed (01/12/2026). All run even after a failure, to fix them at once.
#
#   Verificacoes.new([ [ "rubocop", "bin/rubocop" ] ]).rodar  # => true/false
class Verificacoes
  LINHAS_DA_FALHA = 60

  def initialize(passos, comando: ComandoExterno.new, saida: $stdout, relogio: -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) })
    @passos = passos
    @comando = comando
    @saida = saida
    @relogio = relogio
  end

  def rodar
    falharam = @passos.reject { |nome, *args| passo(nome, args) }.map(&:first)
    @saida.puts(falharam.empty? ? "All checks passed." : "Failed: #{falharam.join(", ")}")
    falharam.empty?
  end

  private

  def passo(nome, args)
    inicio = @relogio.call
    resultado = @comando.rodar(*args)
    linhas = resultado.saida.lines.map(&:rstrip).reject(&:empty?)
    tempo = "#{(@relogio.call - inicio).round}s"
    @saida.puts "#{resultado.ok ? "ok  " : "FAIL"} #{nome} (#{tempo})#{" — #{linhas.last}" if resultado.ok && linhas.any?}"
    detalhar(linhas) unless resultado.ok
    resultado.ok
  end

  # The end of the output: RSpec's totals and rubocop's count are there.
  def detalhar(linhas)
    @saida.puts "     … #{linhas.size - LINHAS_DA_FALHA} lines above, run the check alone" if linhas.size > LINHAS_DA_FALHA
    linhas.last(LINHAS_DA_FALHA).each { |l| @saida.puts "     #{l}" }
  end
end
