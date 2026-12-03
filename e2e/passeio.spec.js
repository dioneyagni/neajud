// Primeiros passos 5/6b (03/12/2026): the guided tour over the sample data.
// The sample is a marked client (the job that makes the real one is proved by
// RSpec); the balloons walk the real pages and the person clicks Próximo.
// It erases its own sample at the end.
const { execFileSync } = require("child_process");
const path = require("path");
const { BASE_URL, runSpec } = require("./support/runner");

runSpec("Passeio E2E Tests", async ({ page, test }) => {
  const NOME = `Cliente de exemplo ${Date.now()}`;
  const balao = (numero) => page.locator(`[data-balao-passeio='${numero}']`);

  await test("The welcome screen starts the tour at the first balloon", async () => {
    execFileSync(path.join(__dirname, "..", "bin", "rails"), ["runner", path.join(__dirname, "support", "marcar_exemplo.rb"), NOME],
                 { env: { ...process.env, RAILS_ENV: "test" }, encoding: "utf8" });
    await page.goto(`${BASE_URL}/boas_vindas`);
    await page.getByRole("button", { name: "Fazer o passeio" }).click();
    await balao(1).waitFor();
    if (!/\/clients\?passeio=1/.test(page.url())) throw new Error(`The first step is not on the clients page: ${page.url()}`);
  });

  await test("Próximo walks every step; Terminar ends on the Painel with no balloon", async () => {
    for (const numero of [1, 2, 3]) {
      await balao(numero).getByRole("link", { name: "Próximo" }).click();
      await balao(numero + 1).waitFor();
    }
    if (!/\/painel\?passeio=4/.test(page.url())) throw new Error(`The last step is not on the Painel: ${page.url()}`);
    await balao(4).getByRole("link", { name: "Terminar" }).click();
    await page.waitForURL(/\/painel$/);
    // Absence is the point: the balloon belongs to the ?passeio= URL only.
    if (await page.locator("[data-balao-passeio]").count()) throw new Error("The balloon stayed after Terminar");
  });

  await test("Sair do passeio closes the balloon on the same page", async () => {
    await page.goto(`${BASE_URL}/passeio?passo=2`);
    await balao(2).waitFor();
    await balao(2).getByRole("link", { name: "Sair do passeio" }).click();
    await page.waitForURL((url) => !url.search.includes("passeio"));
    if (await page.locator("[data-balao-passeio]").count()) throw new Error("The balloon stayed after Sair");
  });

  await test("The sample is erased at the end", async () => {
    await page.locator("#banner-exemplo").getByRole("button", { name: "Apagar o exemplo" }).click(); // the runner accepts the confirm
    await page.getByText("O exemplo foi apagado").waitFor();
  });
});
