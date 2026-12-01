// Primeiros passos 2/6b (decided 20/11/2026, Q1a; canvas "Primeiros passos",
// 12): "O que produzimos" in Parâmetros. The wizard left Calçado and DTF
// marked; a kind turned on brings its menu and its Parameters, one turned
// off takes them away (refused, naming the pedidos, while any is open).
// After `assistente` in E2E_SPECS: it starts from what the wizard marked.
const { BASE_URL, runSpec } = require("./support/runner");

runSpec("O que produzimos E2E Tests", async ({ page, test }) => {
  const linha = (tipo) => page.locator(`#o-que-produzimos [data-tipo='${tipo}']`);
  const menu = () => page.locator("header nav").innerText();
  const abrir = async () => {
    await page.goto(`${BASE_URL}/parametros/edit`);
    await page.locator("#o-que-produzimos").waitFor();
  };

  await test("The section shows the kinds the wizard marked and the ones left off", async () => {
    await abrir();
    const estados = {};
    for (const tipo of ["calcado", "dtf", "corrida", "cor_lisa", "dublagem"]) estados[tipo] = await linha(tipo).locator("input[type=checkbox]").isChecked();
    if (JSON.stringify(estados) !== JSON.stringify({ calcado: true, dtf: true, corrida: false, cor_lisa: false, dublagem: false })) throw new Error(`Switches: ${JSON.stringify(estados)}`);
    // Absence on purpose: Cor lisa is off, so its menu entry must not exist.
    if ((await menu()).includes("Cores")) throw new Error("The menu shows Cores with Cor lisa off");
    if (await page.locator("#parametros-tecido").count()) throw new Error("The tecido's Parameters show with corrida and cor lisa off");
  });

  await test("Turning Cor lisa on brings the menu, the Parameters and the kind of work back", async () => {
    await Promise.all([page.waitForURL("**/parametros/edit"), linha("cor_lisa").locator("input[type=checkbox]").check()]);
    await page.locator("#parametros-tecido").waitFor();
    if (!(await menu()).includes("Cores")) throw new Error("Cores didn't come to the menu");
    await page.goto(`${BASE_URL}/`);
    const tipos = await page.locator("select[data-upload-target='tipo'] option").allInnerTexts();
    if (!tipos.includes("Cor lisa")) throw new Error(`The upload offers ${tipos.join(" | ")}`);
  });

  await test("Turning it off again hides them, or says which pedidos hold it", async () => {
    await abrir();
    await Promise.all([page.waitForURL("**/parametros/edit"), linha("cor_lisa").locator("input[type=checkbox]").uncheck()]);
    await linha("cor_lisa").waitFor();
    const recusa = await linha("cor_lisa").locator(".producao-recusa").count();
    if (recusa) {
      // Another spec left a cor lisa pedido open: the refusal names it and the kind stays on.
      const texto = await linha("cor_lisa").locator(".producao-recusa").innerText();
      if (!/Não dá para desligar Tecido em cor lisa: .*pedido/.test(texto)) throw new Error(`Refusal: ${texto}`);
      if (!(await linha("cor_lisa").locator("input[type=checkbox]").isChecked())) throw new Error("The refused kind was turned off");
    } else if ((await menu()).includes("Cores")) throw new Error("Cores stayed in the menu after turning Cor lisa off");
  });

  await test("Refazer o assistente is in the section", async () => {
    await abrir();
    await page.locator("#o-que-produzimos [data-refazer-assistente]").waitFor();
  });
});
