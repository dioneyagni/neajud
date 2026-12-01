# What bin/testar prints from RSpec's JSON report: the totals and, per
# failure, where, what and the message — not the whole run (01/12/2026).
#
#   ResumoDoRspec.new(JSON.parse(File.read("rspec.json"))).texto
class ResumoDoRspec
  LINHAS_DA_MENSAGEM = 12
  FALHAS_DETALHADAS = 15

  def initialize(relatorio, raiz: Dir.pwd)
    @relatorio = relatorio
    @raiz = "#{raiz}/"
  end

  def texto
    [ *erros_fora_dos_exemplos, *detalhes, *demais, totais ].join("\n")
  end

  def totais
    r = @relatorio.fetch("summary")
    partes = [ "#{r["example_count"]} examples", "#{r["failure_count"]} failures" ]
    partes << "#{r["pending_count"]} pending" if r["pending_count"].to_i.positive?
    fora = r["errors_outside_of_examples_count"].to_i
    partes << "#{fora} errors outside examples" if fora.positive?
    "#{partes.join(", ")} (#{r["duration"].to_f.round(1)}s)"
  end

  private

  def falhas
    @relatorio.fetch("examples", []).select { |e| e["status"] == "failed" }
  end

  # A file that doesn't load reports no example, only these messages.
  def erros_fora_dos_exemplos
    return [] unless @relatorio.dig("summary", "errors_outside_of_examples_count").to_i.positive?

    @relatorio.fetch("messages", []).map { |m| m.lines.first(LINHAS_DA_MENSAGEM * 2).join.rstrip }
  end

  def detalhes
    falhas.first(FALHAS_DETALHADAS).map { |falha| detalhe(falha) }
  end

  def detalhe(falha)
    erro = falha.fetch("exception", {})
    mensagem = erro["message"].to_s.strip.lines.first(LINHAS_DA_MENSAGEM).map { |l| "  #{l.rstrip}" }
    [ "FAIL #{falha["id"]} — #{falha["full_description"]}", "  #{erro["class"]}", *mensagem, *origem(erro), "" ].join("\n")
  end

  # The first backtrace line inside the project, gems left out.
  def origem(erro)
    linha = Array(erro["backtrace"]).find { |l| l.start_with?(@raiz) && !l.include?("/vendor/") }
    linha ? [ "  at #{linha.delete_prefix(@raiz)}" ] : []
  end

  def demais
    resto = falhas.drop(FALHAS_DETALHADAS)
    return [] if resto.empty?

    [ "Also failed:", *resto.map { |f| "  #{f["id"]}" } ]
  end
end
