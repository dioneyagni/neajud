# Etapa 2.14 (conversão): writes the PDF of a montagem .cdr next to its original
# and records pages and time. Runs in ConversaoDaMontagemJob.
# Usage: ConversaoDaMontagem.call(arquivo) # => arquivo.pdf_estado == "pronto"
class ConversaoDaMontagem
  def self.call(arquivo, conversor: ConversorDeMontagem.new)
    resultado = conversor.call(arquivo.approved_version.original_path, arquivo.pdf_path)
    arquivo.update!(pdf_estado: "pronto", pdf_paginas: resultado.fetch(:paginas), pdf_gerado_em: Time.current)
    arquivo
  end
end
