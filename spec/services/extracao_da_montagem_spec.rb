require "rails_helper"

RSpec.describe ExtracaoDaMontagem do
  let(:client) { create(:client) }
  let(:cdr) { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem.cdr"), "application/octet-stream") }
  let(:montagem) do
    ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", em_fila: false, arquivo: Arquivo.new(client: client, category: "complemento"))
  end

  after { FileUtils.rm_rf(Dir[File.join(ArquivoVersion::STORAGE_BASE, "*")].select { |d| [ montagem.uuid, *montagem.fotos.map(&:uuid) ].include?(File.basename(d)) }) }

  it "turns each photo of the montagem into a complemento pointing at it" do
    described_class.call(montagem)
    foto = montagem.reload.fotos.sole
    expect([ montagem.extracao_estado, foto.category, foto.client_id, foto.montagem_id, foto.filename ]).to eq([ "extraida", "complemento", client.id, montagem.id, "montagem-foto-01" ])
    expect(foto.approved_version.reload.preview_file).to be_present
  end

  it "does nothing when the montagem was already extracted" do
    described_class.call(montagem)
    expect { described_class.call(montagem.reload) }.not_to change(Arquivo, :count)
  end

  it "marks a montagem with no photo as sem_fotos" do
    extrator = instance_double(ExtratorDeMontagem, call: [])
    described_class.call(montagem, extrator: extrator)
    expect(montagem.reload.extracao_estado).to eq("sem_fotos")
  end
end

RSpec.describe ExtracaoDaMontagemJob do
  let(:cdr) { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem.cdr"), "application/octet-stream") }
  let(:montagem) { ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", em_fila: false, arquivo: Arquivo.new(category: "complemento")) }

  after { FileUtils.rm_rf(File.join(ArquivoVersion::STORAGE_BASE, montagem.uuid)) }

  it "marks the montagem falhou and logs one line with its uuid when the extractor fails" do
    extrator = instance_double(ExtratorDeMontagem)
    allow(extrator).to receive(:call).and_raise(ExtratorDeMontagem::Falha, "exited 2")
    expect(Rails.logger).to receive(:error).with(/failed montagem #{montagem.uuid}: ExtratorDeMontagem::Falha: exited 2/)
    described_class.perform_now(montagem.id, extrator: extrator)
    expect(montagem.reload.extracao_estado).to eq("falhou")
  end

  # Jobs run inline in RSpec: the upload of a .cdr extracts its photo, and the
  # photo (a complemento with montagem_id) isn't taken for a montagem again.
  it "runs after the upload of a .cdr, and not for its photo" do
    arquivo = ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", arquivo: Arquivo.new(category: "complemento"))
    foto = arquivo.reload.fotos.sole
    expect([ arquivo.montagem?, foto.montagem?, arquivo.extracao_estado, foto.extracao_estado ]).to eq([ true, false, "extraida", nil ])
  ensure
    FileUtils.rm_rf([ arquivo, foto ].compact.map { |a| File.join(ArquivoVersion::STORAGE_BASE, a.uuid) })
  end
end
