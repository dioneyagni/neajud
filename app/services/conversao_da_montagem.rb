# Etapa 2.14 (conversão): writes the PDF of a montagem .cdr next to its original,
# records pages, time and the caveat (if any), and makes its preview (the gallery card shows it). A
# preview that fails never loses the PDF: it is logged on one line.
# Runs in ConversaoDaMontagemJob.
# Usage: ConversaoDaMontagem.call(arquivo) # => arquivo.pdf_estado == "pronto"
class ConversaoDaMontagem
  def self.call(arquivo, conversor: ConversorDeMontagem.new, previa: PreviaDoPdf)
    resultado = conversor.call(arquivo.approved_version.original_path, arquivo.pdf_path)
    arquivo.update!(pdf_estado: "pronto", pdf_paginas: resultado.fetch(:paginas), pdf_aviso: resultado[:aviso], pdf_gerado_em: Time.current)
    guardar_previa(arquivo, previa)
    arquivo
  end

  def self.guardar_previa(arquivo, previa)
    versao = arquivo.approved_version
    saida = previa.call(arquivo.pdf_path, File.join(versao.storage_dir, "preview", "preview.png"))
    versao.update!(preview_file: saida.to_s)
  rescue PreviaDoPdf::Falha => e
    Rails.logger.error "[ConversaoDaMontagem] preview failed montagem #{arquivo.uuid}: #{e.message}"
  end
  private_class_method :guardar_previa
end
