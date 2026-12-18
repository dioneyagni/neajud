// Primeiros passos 2/6b (decided 20/11/2026, Q1a; canvas "Primeiros passos",
// 12): "O que produzimos" in Parâmetros. The wizard left Calçado and DTF
// marked; a kind turned on brings its menu and its Parameters, one turned
// off takes them away (refused, naming the pedidos, while any is open).
// After `assistente` in E2E_SPECS: it starts from what the wizard marked.
const { BASE_URL, runSpec } = require("./support/runner");

runSpec("O que produzimos E2E Tests", async ({ page, test }) => {
  const linha = (tipo) => page.locator(`#o-que-produzimos [data-tipo='${tipo}']`);
  const menu = () => page.locator("header nav").textContent();
  // Turbo follows the redirect back to the same URL: wait for the row to show
  // the answer — "desligado", a refusal, or the open pedidos — not for a load.
  const virar = async (tipo, ligado) => {
    const campo = linha(tipo).locator("input[type=checkbox]");
    await (ligado ? campo.check() : campo.uncheck());
    const resposta = ligado ? linha(tipo).locator(".producao-situacao:not(:has-text('desligado'))") : linha(tipo).locator(".producao-situacao:has-text('desligado'), .producao-recusa");
    await resposta.first().waitFor();
  };
  const abrir = async () => {
    await page.goto(`${BASE_URL}/parametros/edit`);
    await page.locator("#o-que-produzimos").waitFor();
  };

  await test("The section shows the kinds the wizard marked (all five)", async () => {
    await abrir();
    for (const tipo of ["calcado", "dtf", "corrida", "cor_lisa", "dublagem"]) {
      if (!(await linha(tipo).locator("input[type=checkbox]").isChecked())) throw new Error(`${tipo} is off`);
    }
    if (!(await menu()).includes("Cores")) throw new Error("The menu lacks Cores with Cor lisa on");
  });

  await test("Turning Cor lisa off hides its menu and Parameters, or says which pedidos hold it", async () => {
    await virar("cor_lisa", false);
    await linha("cor_lisa").waitFor();
    if (await linha("cor_lisa").locator(".producao-recusa").count()) {
      // Earlier specs leave cor lisa pedidos open: the refusal names them and the kind stays on.
      const texto = await linha("cor_lisa").locator(".producao-recusa").innerText();
      if (!/Não dá para desligar Tecido em cor lisa: .*pedido/.test(texto)) throw new Error(`Refusal: ${texto}`);
      if (!(await linha("cor_lisa").locator("input[type=checkbox]").isChecked())) throw new Error("The refused kind was turned off");
      if (!(await menu()).includes("Cores")) throw new Error("Cores left the menu although the kind stayed on");
      return;
    }
    if ((await menu()).includes("Cores")) throw new Error("Cores stayed in the menu after turning Cor lisa off");
    const tipos = await page.goto(`${BASE_URL}/`).then(() => page.locator("select[data-upload-target='tipo'] option").allInnerTexts());
    if (tipos.includes("Cor lisa")) throw new Error(`The upload still offers ${tipos.join(" | ")}`);
    await abrir();
    await virar("cor_lisa", true);
    await page.locator("#parametros-tecido").waitFor();
    if (!(await menu()).includes("Cores")) throw new Error("Cores didn't come back to the menu");
  });

  await test("Refazer o assistente is in the section", async () => {
    await abrir();
    await page.locator("#o-que-produzimos [data-refazer-assistente]").waitFor();
  });
});
