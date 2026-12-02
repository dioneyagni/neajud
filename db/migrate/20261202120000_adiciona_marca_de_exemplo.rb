# Primeiros passos 3/6: a record that is sample data carries `exemplo`; each
# person chooses to see it or not (users.mostra_exemplo). Arte has no column:
# it follows its arquivos (Visibilidade::EXEMPLO_DA_ARTE).
class AdicionaMarcaDeExemplo < ActiveRecord::Migration[8.1]
  TABELAS = %i[clients moldes arquivos pedidos].freeze

  def change
    TABELAS.each do |tabela|
      add_column tabela, :exemplo, :boolean, default: false, null: false
      add_index tabela, :exemplo
    end
    add_column :users, :mostra_exemplo, :boolean, default: true, null: false
  end
end
