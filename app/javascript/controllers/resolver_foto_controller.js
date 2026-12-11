import { Controller } from "@hotwired/stimulus"

// The "Resolver foto" dialog (Etapa 2.14, 3/3b): the cliente narrows the moldes;
// "Criar arte nova" asks number, name and the production file, "Escolher arte que
// já existe" lists the molde's artes like the pedido's "Adicionar arte". Only the
// fieldset of the mode in use is enabled, so the other one's required fields
// never block the submit.
export default class extends Controller {
  static targets = ["cliente", "molde", "referencia", "artes", "nova", "existente", "abaNova", "abaExistente"]
  static values = { url: String }

  connect() {
    this.filtrarMoldes()
  }

  modoNova() { this.alternar(false) }
  modoExistente() { this.alternar(true) }

  alternar(existente) {
    this.novaTarget.hidden = existente
    this.novaTarget.disabled = existente
    this.existenteTarget.hidden = !existente
    this.existenteTarget.disabled = !existente
    this.abaNovaTarget.className = `btn btn-sm ${existente ? "btn-secondary" : "btn-primary"}`
    this.abaExistenteTarget.className = `btn btn-sm ${existente ? "btn-primary" : "btn-secondary"}`
    if (existente) this.carregar(true)
  }

  filtrarMoldes() {
    const cliente = this.clienteTarget.value
    let escolhidoVisivel = false
    Array.from(this.moldeTarget.options).forEach((opcao) => {
      if (!opcao.value) return
      const mostra = !cliente || opcao.dataset.cliente === cliente
      opcao.hidden = !mostra
      opcao.disabled = !mostra
      if (mostra && opcao.selected) escolhidoVisivel = true
    })
    if (!escolhidoVisivel) this.moldeTarget.value = ""
    this.escolherMolde()
  }

  escolherMolde() {
    this.referenciaTarget.innerHTML = '<option value="">Todas as referências</option>'
    this.referenciaTarget.hidden = true
    if (!this.existenteTarget.disabled) this.carregar(true)
  }

  escolherReferencia() {
    this.carregar(false)
  }

  async carregar(comReferencias) {
    if (!this.moldeTarget.value) {
      this.artesTarget.innerHTML = '<p class="page-hint">Escolha o molde para ver as artes.</p>'
      return
    }
    const params = new URLSearchParams({ molde_uuid: this.moldeTarget.value, referencia_uuid: this.referenciaTarget.value })
    const resposta = await fetch(`${this.urlValue}?${params}`, { headers: { "Accept": "application/json" } })
    if (!resposta.ok) return

    const dados = await resposta.json()
    if (comReferencias) {
      this.referenciaTarget.innerHTML = '<option value="">Todas as referências</option>' +
        dados.referencias.map((r) => `<option value="${r.uuid}">${this.escapar(r.nome)}</option>`).join("")
      this.referenciaTarget.hidden = false
    }
    this.artesTarget.innerHTML = dados.artes.length ? dados.artes.map((a) => this.card(a)).join("") : '<p class="page-hint">Nenhuma arte neste molde.</p>'
  }

  card(arte) {
    const previa = arte.preview ? `<img class="pedido-adicionar-thumb" src="${arte.preview}" alt="" loading="lazy">` : '<div class="pedido-adicionar-thumb pedido-adicionar-thumb--vazio">sem preview</div>'
    return `<label class="pedido-adicionar-arte resolver-foto-arte">
      ${previa}
      <strong>${this.escapar(arte.titulo)}</strong>
      <span>${this.escapar(arte.resumo || "")}</span>
      <input type="radio" name="arte_uuid" value="${arte.arquivo_uuid}" required> Escolher
    </label>`
  }

  escapar(texto) {
    const div = document.createElement("div")
    div.textContent = texto
    return div.innerHTML.replace(/"/g, "&quot;")
  }
}
