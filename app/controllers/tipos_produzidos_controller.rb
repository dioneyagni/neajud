# "O que produzimos" in Parâmetros › Empresa (Primeiros passos 2/6b, canvas
# "Primeiros passos", 12): a switch per kind, saved as it is flipped.
# Turning off a kind with pedidos open is refused on its row, saying which.
class TiposProduzidosController < ApplicationController
  exige_dono
  # The empresa's own parameters: never a client's records.
  nao_le_registros

  # Usage: PATCH /parametros/producao (tipo=dtf, ligado=0|1)
  def update
    empresa = Empresa.atual
    tipo = params[:tipo].to_s
    return head :unprocessable_content unless ConteudoDoAssistente.tipos.key?(tipo)

    if empresa.update(tipos_produzidos: com_o_tipo(tipo, params[:ligado] == "1"))
      redirect_to edit_parametros_path, notice: "O que produzimos foi salvo."
    else
      redirect_to edit_parametros_path, flash: { producao_recusada: { "tipo" => tipo, "motivo" => empresa.errors.map(&:message).to_sentence } }
    end
  end

  private

  # In the file's order, as the wizard saves them.
  def com_o_tipo(tipo, ligado)
    atuais = OQueProduzimos.atual.chaves
    ConteudoDoAssistente.tipos.keys & (ligado ? atuais + [ tipo ] : atuais - [ tipo ])
  end
end
