import { Controller } from "@hotwired/stimulus"

// The "Gerenciar" button of an arte's page (reestilização 3a-2): shows/hides the
// panel that holds everything that edits. The panel is always in the DOM, only
// `hidden` (Turbo Streams and morph refreshes need their targets). The choice
// stays in the browser, so whoever manages arts every day keeps it open.
const CHAVE = "neajud.gerenciar-aberto"

export default class extends Controller {
  static values = { painel: String }

  connect() {
    this.preservar = this.preservar.bind(this)
    document.addEventListener("turbo:before-morph-attribute", this.preservar)
    this.aplicar(localStorage.getItem(CHAVE) === "1")
  }

  disconnect() {
    document.removeEventListener("turbo:before-morph-attribute", this.preservar)
  }

  alternar() {
    const abrir = this.painel.hidden
    localStorage.setItem(CHAVE, abrir ? "1" : "0")
    this.aplicar(abrir)
  }

  aplicar(aberto) {
    this.painel.hidden = !aberto
    this.element.setAttribute("aria-expanded", String(aberto))
    this.element.classList.toggle("d-btn-active", aberto)
  }

  // A morph refresh brings the server's closed panel back: keep what the user chose.
  preservar(event) {
    const alvo = event.target
    if (alvo !== this.painel && alvo !== this.element) return
    if (["hidden", "aria-expanded", "class"].includes(event.detail.attributeName)) event.preventDefault()
  }

  get painel() {
    return document.getElementById(this.painelValue)
  }
}
