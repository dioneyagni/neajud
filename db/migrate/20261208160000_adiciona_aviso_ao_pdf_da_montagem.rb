# Etapa 2.14 (conversão): o PDF pode sair com ressalva (arte sem recorte, arte não
# lida); o texto fica na montagem para a página mostrar.
class AdicionaAvisoAoPdfDaMontagem < ActiveRecord::Migration[8.1]
  def change
    add_column :arquivos, :pdf_aviso, :string
  end
end
