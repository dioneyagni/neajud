require "open3"
require "json"

# The project's interface to the montagem → PDF conversion (Etapa 2.14):
# runs bin/montagem-para-pdf.py (libcdr + cairosvg), which keeps the WHOLE
# drawing, not only the Corel page. Never call it inside a request (the job does).
# Usage: ConversorDeMontagem.new.call("/…/montagem.cdr", "/…/montagem.pdf") # => { paginas: 2, aviso: nil }
#        `aviso` is a sentence when the PDF has a caveat (art without clip, art not read).
class ConversorDeMontagem
  Falha = Class.new(StandardError)
  SCRIPT = Rails.root.join("bin/montagem-para-pdf.py").to_s

  def initialize(comando: [ "python3", SCRIPT ])
    @comando = comando
  end

  def call(origem, destino)
    FileUtils.mkdir_p(File.dirname(destino))
    saida, erro, status = Open3.capture3(*@comando, origem.to_s, destino.to_s)
    raise Falha, "converter exited #{status.exitstatus} on #{origem.inspect}: #{erro.strip.presence || 'no message'}" unless status.success?

    paginas(saida, origem)
  end

  private

  def paginas(saida, origem)
    resposta = JSON.parse(saida)
    { paginas: Integer(resposta.fetch("paginas")), aviso: resposta["aviso"].presence }
  rescue JSON::ParserError, KeyError, ArgumentError, TypeError => e
    raise Falha, "converter answered an unexpected result for #{origem.inspect} (#{e.class}: #{e.message}); expected JSON like {\"paginas\": 2, \"aviso\": null}"
  end
end
