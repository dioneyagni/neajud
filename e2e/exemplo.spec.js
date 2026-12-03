// Primeiros passos 3/6 (decided 26/11/2026, Q3a): the sample data is marked;
// the banner tells the team, each person hides and shows it, and the dono
// erases it into the Lixeira. A client marked `exemplo` stands in for the
// 4/6's data. Last in E2E_SPECS: it erases only its own marked client.
const { execFileSync } = require("child_process");
const path = require("path");
const { BASE_URL, runSpec } = require("./support/runner");

runSpec("Exemplo E2E Tests", async ({ page, test }) => {
  const NOME = `Cliente de exemplo ${Date.now()}`;
  const banner = page.locator("#banner-exemplo");
  const abrir = async () => { await page.goto(`${BASE_URL}/clients`); await page.locator("h1, h2").first().waitFor(); };
  // The DTF's, the tecido's, the calçado's and the dublagem's delivered pedido: the wizard marked every kind.
  const entreguesDoExemplo = async () => ((await (await page.request.get(`${BASE_URL}/pedidos?status=entregue`)).text()).match(/<td>\s*Cliente de exemplo\s*<\/td>/g) || []).length;
  const lista = async () => (await page.locator("main").innerText());

  await test("The banner tells the team the sample data is shown", async () => {
    execFileSync(path.join(__dirname, "..", "bin", "rails"), ["runner", path.join(__dirname, "support", "marcar_exemplo.rb"), NOME],
                 { env: { ...process.env, RAILS_ENV: "test" }, encoding: "utf8" });
    await abrir();
    await banner.getByText("Você está vendo dados de exemplo").waitFor();
    if (!(await lista()).includes(NOME)) throw new Error("The sample client is not listed");
  });

  await test("Hiding takes the sample off the list; showing brings it back", async () => {
    await banner.getByRole("button", { name: "Ocultar o exemplo" }).click();
    await banner.getByText("O exemplo está oculto").waitFor();
    if ((await lista()).includes(NOME)) throw new Error("The sample client stayed listed while hidden");
    await banner.getByRole("button", { name: "Mostrar o exemplo" }).click();
    await banner.getByText("Você está vendo dados de exemplo").waitFor();
    if (!(await lista()).includes(NOME)) throw new Error("The sample client did not come back");
  });

  await test("The dono erases the sample, which goes to the Lixeira", async () => {
    await banner.getByRole("button", { name: "Apagar o exemplo" }).click(); // the runner accepts the confirm dialog
    await page.getByText("O exemplo foi apagado").waitFor();
    if (await banner.count()) throw new Error("The banner stayed with no sample data left");
    if ((await lista()).includes(NOME)) throw new Error("The erased sample is still listed");
  });

  await test("The dono creates the sample from Parâmetros: a pedido per stage of every kind, then erases it", async () => {
    await page.goto(`${BASE_URL}/parametros/edit`);
    await page.getByRole("button", { name: "Criar o exemplo" }).click();
    await page.getByText("Criando o exemplo").waitFor();
    // The job processes the sample files and ends with the delivered pedido, on the list's table: that is the
    // proof (the client alone shows earlier, in the pickers). Polled with a deadline, not slept on.
    const prazo = Date.now() + 120000;
    while ((await entreguesDoExemplo()) < 4) {
      if (Date.now() > prazo) throw new Error("The sample's delivered pedidos (DTF, tecido, calçado and dublagem) never showed on the list");
      await new Promise((resolve) => setTimeout(resolve, 2000));
    }
    await page.goto(`${BASE_URL}/pedidos`);
    await banner.getByText("Você está vendo dados de exemplo").waitFor();
    // One sample pedido in each stage: the list filtered by it shows the sample client.
    for (const status of ["rascunho", "confirmado", "em_producao", "entregue"]) {
      await page.goto(`${BASE_URL}/pedidos?status=${status}`);
      await page.locator("table.clients-table td", { hasText: /^Cliente de exemplo$/ }).first().waitFor({ timeout: 10000 }).catch(() => { throw new Error(`No sample pedido ${status} on the list`); });
    }
    await banner.getByRole("button", { name: "Apagar o exemplo" }).click();
    await page.getByText("O exemplo foi apagado").waitFor();
  });
});
