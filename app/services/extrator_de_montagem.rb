require "open3"
require "json"

# The project's interface to the montagem extraction (Etapa 2.14, 2/3): runs
# bin/extrair-montagem.py (Python: Pillow, numpy, zstandard) and returns the
# photos found in a .cdr or .ai, in page order. Never call it inside a request:
# it reads a whole file (ExtracaoDaMontagemJob does).
# Usage: ExtratorDeMontagem.new.call("/…/montagem.cdr", pasta)
#        # => [{ arquivo: "/…/foto_00.tif", largura: 852, altura: 432 }]
class ExtratorDeMontagem
  Falha = Class.new(StandardError)
  SCRIPT = Rails.root.join("bin/extrair-montagem.py").to_s

  def initialize(comando: [ "python3", SCRIPT ])
    @comando = comando
  end

  def call(caminho, pasta)
    saida, erro, status = Open3.capture3(*@comando, caminho.to_s, pasta.to_s)
    raise Falha, "extractor exited #{status.exitstatus} on #{caminho.inspect}: #{erro.strip.presence || 'no message'}" unless status.success?

    lista(saida, pasta, caminho)
  end

  private

  def lista(saida, pasta, caminho)
    JSON.parse(saida).map do |foto|
      { arquivo: File.join(pasta, foto.fetch("arquivo")), largura: foto["largura"], altura: foto["altura"] }
    end
  rescue JSON::ParserError, KeyError => e
    raise Falha, "extractor answered an unexpected list for #{caminho.inspect} (#{e.class}: #{e.message}); expected a JSON list of {arquivo, largura, altura}"
  end
end
