import { Controller } from "@hotwired/stimulus"

// Menu do cabeçalho abaixo de lg: o botão abre e fecha o painel dos links.
// Em lg ou mais o CSS (lg:flex) mostra o painel sempre; aqui só se mexe em
// hidden. Fecha ao clicar num link, ao apertar Esc e ao navegar.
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

  fecharComEsc(evento) {
    if (evento.key === "Escape") this.fechar()
  }

  connect() {
    this.aoTeclar = (evento) => this.fecharComEsc(evento)
    document.addEventListener("keydown", this.aoTeclar)
  }

  disconnect() {
    document.removeEventListener("keydown", this.aoTeclar)
  }
}
