import { Controller } from "@hotwired/stimulus"

// Menu do cabeçalho abaixo de lg: o botão (ou o "Menu" do dock) abre e fecha o
// painel dos grupos. Em lg ou mais o CSS mostra os grupos como dropdowns do
// daisyUI (abrem por foco, sem JS); aqui só se mexe em hidden. Fecha com Esc.
export default class extends Controller {
  static targets = ["botao", "painel"]

  alternar() {
    this.painelTarget.classList.contains("hidden") ? this.abrir() : this.fechar()
  }

  abrir() {
    this.painelTarget.classList.remove("hidden")
    this.botaoTarget.setAttribute("aria-expanded", "true")
  }

  fechar() {
    this.painelTarget.classList.add("hidden")
    this.botaoTarget.setAttribute("aria-expanded", "false")
  }

  aoTeclar(evento) {
    if (evento.key === "Escape") this.fechar()
  }

  connect() {
    this.teclar = (evento) => this.aoTeclar(evento)
    document.addEventListener("keydown", this.teclar)
  }

  disconnect() {
    document.removeEventListener("keydown", this.teclar)
  }
}
