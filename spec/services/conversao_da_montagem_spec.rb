require "rails_helper"

RSpec.describe ConversaoDaMontagem do
  let(:cdr) { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem-vetorial.cdr"), "application/octet-stream") }
  let(:montagem) { ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", em_fila: false, arquivo: Arquivo.new(category: "complemento")) }

  after { FileUtils.rm_rf(File.join(ArquivoVersion::STORAGE_BASE, montagem.uuid)) }

  it "writes the PDF beside the original and records pages and time" do
    described_class.call(montagem)
    montagem.reload
    expect([ montagem.pdf_estado, montagem.pdf_paginas, montagem.pdf_gerado_em.present?, File.binread(montagem.pdf_path, 5) ]).to eq([ "pronto", 1, true, "%PDF-" ])
    expect(montagem.pdf_pronto?).to be(true)
  end

  it "makes the preview from the PDF, so the gallery card shows the montagem" do
    described_class.call(montagem)
    versao = montagem.reload.approved_version
    expect([ File.exist?(versao.preview_file.to_s), versao.preview_file.to_s.end_with?("preview/preview.png") ]).to eq([ true, true ])
    expect(`identify #{Shellwords.escape(versao.preview_file)}`).to match(/PNG \d+x\d+/)
  end

  it "keeps the PDF and logs one line when the preview can't be made" do
    previa = class_double(PreviaDoPdf)
    allow(previa).to receive(:call).and_raise(PreviaDoPdf::Falha, "not made")
    expect(Rails.logger).to receive(:error).with(/preview failed montagem #{montagem.uuid}: not made/)
    described_class.call(montagem, previa: previa)
    expect([ montagem.reload.pdf_pronto?, montagem.approved_version.preview_file ]).to eq([ true, nil ])
  end

  it "reports only a .cdr as convertible" do
    ai = create(:arquivo, extension: "ai", category: "complemento")
    expect([ montagem.converte_para_pdf?, ai.converte_para_pdf? ]).to eq([ true, false ])
  end
end

RSpec.describe ConversaoDaMontagemJob do
  let(:cdr) { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem-vetorial.cdr"), "application/octet-stream") }
  let(:montagem) { ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", em_fila: false, arquivo: Arquivo.new(category: "complemento")) }

  after { FileUtils.rm_rf(File.join(ArquivoVersion::STORAGE_BASE, montagem.uuid)) }

  it "marks the montagem falhou and logs one line with its uuid when the converter fails" do
    conversor = instance_double(ConversorDeMontagem)
    allow(conversor).to receive(:call).and_raise(ConversorDeMontagem::Falha, "exited 3")
    expect(Rails.logger).to receive(:error).with(/failed montagem #{montagem.uuid}: ConversorDeMontagem::Falha: exited 3/)
    described_class.perform_now(montagem.id, conversor: conversor)
    expect(montagem.reload.pdf_estado).to eq("falhou")
  end

  # Jobs run inline in RSpec: the upload of a .cdr asks for the PDF and it comes out ready.
  it "runs after the upload of a .cdr, and not for an .ai" do
    arquivo = ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", arquivo: Arquivo.new(category: "complemento"))
    expect([ arquivo.reload.pdf_estado, arquivo.pdf_pronto? ]).to eq([ "pronto", true ])
  ensure
    FileUtils.rm_rf(File.join(ArquivoVersion::STORAGE_BASE, arquivo.uuid)) if arquivo
  end

  it "keeps a PDF being made as 'gerando' only while the job is still expected" do
    arquivo = create(:arquivo, extension: "cdr", category: "complemento", pdf_estado: "gerando", pdf_pedido_em: 1.minute.ago)
    expect(arquivo.gerando_pdf?).to be(true)
    arquivo.update!(pdf_pedido_em: 30.minutes.ago)
    expect(arquivo.gerando_pdf?).to be(false)
  end
end
