# A montagem .cdr uploaded without the conversion (em_fila: false) whose PDF is
# drawn here with ImageMagick: left half red, right half blue, 200 × 100 points.
# The area specs need a PDF, not libcdr/cairosvg (which the dev machine may lack).
module MontagemComPdf
  def montagem_com_pdf
    cdr = Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem-vetorial.cdr"), "application/octet-stream")
    montagem = ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", em_fila: false, arquivo: Arquivo.new(category: "complemento"))
    FileUtils.mkdir_p(File.dirname(montagem.pdf_path))
    system("convert", "-size", "200x100", "xc:blue", "-fill", "red", "-draw", "rectangle 0,0 99,99", "-units", "PixelsPerInch", "-density", "72", montagem.pdf_path, exception: true)
    montagem.update!(pdf_estado: "pronto", pdf_paginas: 1, pdf_gerado_em: Time.current)
    montagem
  end

  def apagar_montagem(montagem)
    FileUtils.rm_rf(File.join(ArquivoVersion::STORAGE_BASE, montagem.uuid)) if montagem
  end
end
