require "rails_helper"

# Etapa 2.14 (conversão): the montagem's PDF, whole drawing.
RSpec.describe "PDF da montagem", type: :request do
  let(:cdr) { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem-vetorial.cdr"), "application/octet-stream") }
  let(:montagem) { ArquivoUploadService.call(cdr, remote_ip: "1.2.3.4", em_fila: false, arquivo: Arquivo.new(category: "complemento")) }

  after { FileUtils.rm_rf(File.join(ArquivoVersion::STORAGE_BASE, montagem.uuid)) }

  it "offers to make the PDF of an older montagem, and shows it ready" do
    get arquivo_path(montagem)
    expect(response.body).to include("Ainda não há PDF deste arquivo.", "Gerar PDF")
    post arquivo_pdf_path(montagem)
    expect(response).to redirect_to(arquivo_path(montagem))
    get arquivo_path(montagem)
    expect(response.body).to include("1 página", "Baixar PDF", "Gerar de novo")
  end

  it "shows the preview on the montagem's page once the PDF is made" do
    ConversaoDaMontagem.call(montagem)
    get arquivo_path(montagem)
    expect(response.body).to include(preview_arquivo_path(montagem))
    get preview_arquivo_path(montagem)
    expect([ response.status, response.media_type ]).to eq([ 200, "image/png" ])
  end

  it "downloads the PDF under the montagem's name" do
    ConversaoDaMontagem.call(montagem)
    get arquivo_pdf_path(montagem)
    expect([ response.status, response.media_type, response.headers["Content-Disposition"] ]).to match([ 200, "application/pdf", /montagem-vetorial\.pdf/ ])
  end

  it "answers 404 while there is no PDF, and for a file that is not a .cdr" do
    get arquivo_pdf_path(montagem)
    expect(response).to have_http_status(:not_found)
    ai = create(:arquivo, extension: "ai", category: "complemento")
    get arquivo_pdf_path(ai)
    expect(response).to have_http_status(:not_found)
  end

  it "shows the failed state with a way to try again" do
    montagem.update_columns(pdf_estado: "falhou")
    get arquivo_path(montagem)
    expect(response.body).to include("Não foi possível gerar o PDF", "Tentar de novo")
  end

  it "shows 'Gerando…' while it is being made" do
    montagem.update_columns(pdf_estado: "gerando", pdf_pedido_em: Time.current)
    get arquivo_path(montagem)
    expect(response.body).to include("Gerando o PDF")
  end

  it "asking for the PDF needs artes: editar; downloading needs baixar_producao" do
    entrar_com_funcao(niveis: { "artes" => 1 })
    post arquivo_pdf_path(montagem)
    expect(response).to have_http_status(:forbidden)
    ConversaoDaMontagem.call(montagem)
    get arquivo_pdf_path(montagem)
    expect(response).to have_http_status(:forbidden)
  end

  it "shows the caveat the PDF came out with" do
    ConversaoDaMontagem.call(montagem)
    montagem.update!(pdf_aviso: "A arte foi para uma página à parte, sem recorte.")
    get arquivo_path(montagem)
    expect(response.body).to include("Atenção:", "página à parte")
  end
end
