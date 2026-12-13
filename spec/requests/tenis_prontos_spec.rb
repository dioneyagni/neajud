require "rails_helper"

# Etapa 2.14 (3/3c2): the finished shoe's photo, sent to the arte from its page.
RSpec.describe "Tênis pronto", type: :request do
  let!(:arte) { create(:arquivo, category: "artes", filename: "arte-bluey") }

  it "keeps the photo as a complemento tied to the arte, shown on its page and as a card tag" do
    post arquivo_tenis_pronto_path(arte), params: { foto: fixture_file_upload("01.tif", "image/tiff") }

    expect(response).to redirect_to(arquivo_path(arte))
    foto = Arquivo.find_by!(foto_da_arte_id: arte.arte_id)
    expect(foto).to have_attributes(category: "complemento", montagem_id: nil, client_id: arte.client_id)
    expect(arte.arte.tenis_prontos).to eq([ foto ])
    expect(arte.arte.projetos_do_tenis).to be_empty
    get arquivo_path(arte)
    expect(response.body).to include("Foto do tênis pronto", foto.uuid)
    get arquivos_path
    expect(response.body).to include("stamp-card-pronto")
  end

  it "is not listed as a montagem received from the cliente" do
    arte.update!(client: create(:client))
    post arquivo_tenis_pronto_path(arte), params: { foto: fixture_file_upload("01.tif", "image/tiff") }

    get client_path(arte.client)
    expect(response.body).not_to include(Arquivo.find_by!(foto_da_arte_id: arte.arte_id).uuid)
  end

  it "refuses what is not an image, and a missing file" do
    post arquivo_tenis_pronto_path(arte), params: { foto: fixture_file_upload("montagem.cdr", "application/octet-stream") }
    expect(flash[:alert]).to include("expected an image")
    post arquivo_tenis_pronto_path(arte)
    expect(flash[:alert]).to include("Choose the photo")
    expect(Arquivo.where(foto_da_arte_id: arte.arte_id)).to be_empty
  end

  it "removes it through Dispensar, to the trash" do
    post arquivo_tenis_pronto_path(arte), params: { foto: fixture_file_upload("01.tif", "image/tiff") }
    foto = Arquivo.find_by!(foto_da_arte_id: arte.arte_id)

    post arquivo_dispensa_path(foto)

    expect(foto.reload.deleted_at).to be_present
    get arquivo_path(arte)
    expect(response.body).not_to include("data-foto=\"#{foto.uuid}\"")
  end
end
