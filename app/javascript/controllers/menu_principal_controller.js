import { Controller } from "@hotwired/stimulus"

// Menu do cabeçalho. Abaixo de lg o botão (ou o "Menu" do dock) abre e fecha o
// painel; em lg ou mais o CSS do Tailwind o mostra sempre. Os grupos são
// <details> do daisyUI: aqui só se fecha o que ficou aberto (outro grupo, clique
// fora, Esc), porque o <details> sozinho não faz isso.
export default class extends Controller {
  static targets = ["botao", "painel", "grupo"]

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
    this.fecharGrupos()
  }

  fecharOutros(evento) {
    if (!evento.currentTarget.open) return
    this.grupoTargets.filter((grupo) => grupo !== evento.currentTarget).forEach((grupo) => (grupo.open = false))
  }

  fecharGrupos() {
    this.grupoTargets.forEach((grupo) => (grupo.open = false))
  }

  aoTeclar(evento) {
    if (evento.key === "Escape") this.fechar()
  }

  aoClicarFora(evento) {
    if (!this.element.contains(evento.target)) this.fecharGrupos()
  }

  connect() {
    this.teclar = (evento) => this.aoTeclar(evento)
    this.clicar = (evento) => this.aoClicarFora(evento)
    document.addEventListener("keydown", this.teclar)
    document.addEventListener("click", this.clicar)
  }

  disconnect() {
    document.removeEventListener("keydown", this.teclar)
    document.removeEventListener("click", this.clicar)
  }
}
