# Primeiros passos 5/6a: who still has to see the welcome screen once. Default
# false on purpose — everyone who already exists (and every fixture) is not
# "new"; only ConfiguracaoInicialService and CadastroDeUsuarioService turn it on.
class AdicionaBoasVindasAoUser < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :boas_vindas_pendente, :boolean, default: false, null: false
  end
end
