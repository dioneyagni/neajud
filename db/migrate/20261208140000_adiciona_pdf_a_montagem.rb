# Etapa 2.14 (conversão): o PDF da montagem .cdr é gerado em job; a montagem
# guarda em que ponto está (gerando, pronto, falhou), quando foi pedido, quando
# ficou pronto e quantas páginas tem.
class AdicionaPdfAMontagem < ActiveRecord::Migration[8.1]
  def change
    add_column :arquivos, :pdf_estado, :string
    add_column :arquivos, :pdf_paginas, :integer
    add_column :arquivos, :pdf_pedido_em, :datetime
    add_column :arquivos, :pdf_gerado_em, :datetime
  end
end
