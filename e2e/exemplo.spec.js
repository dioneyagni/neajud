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
    page.once("dialog", (dialogo) => dialogo.accept());
    await banner.getByRole("button", { name: "Apagar o exemplo" }).click();
    await page.getByText("O exemplo foi apagado").waitFor();
    if (await banner.count()) throw new Error("The banner stayed with no sample data left");
    if ((await lista()).includes(NOME)) throw new Error("The erased sample is still listed");
  });
});
