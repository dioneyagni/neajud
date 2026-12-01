# A fake ComandoExterno: answers by the start of the command line and records
# what ran, so no spec calls gh or git.
class ComandoFalso
  attr_reader :rodados

  # respostas: { "gh pr view 7" => "output" or [ "output", false ] }
  def initialize(respostas = {})
    @respostas = respostas
    @rodados = []
  end

  def rodar(*args)
    linha = args.join(" ")
    @rodados << linha
    saida, ok = Array(@respostas.find { |inicio, _| linha.start_with?(inicio) }&.last || "")
    ComandoExterno::Resultado.new(saida.to_s, ok != false)
  end
end
