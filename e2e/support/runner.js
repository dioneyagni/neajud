// Shared harness for e2e/*.spec.js: one browser page per spec file, tests run
// sequentially and a failure never aborts the rest, and a "Results:" line that
// bin/e2e output (and CI logs) are read by.

const { chromium } = require("playwright");
const { entrar } = require("./sessao");

// Set by bin/e2e (E2E_PORT, default 3001) so the dev server on :3000 is never
// involved. Running one spec by hand: start `bin/rails s -e test -p 3001
// -P tmp/pids/e2e-server.pid` and call node without the variable.
const BASE_URL = process.env.E2E_BASE_URL || "http://localhost:3001";
const HEADED = process.argv.includes("--headed") || process.argv.includes("-h");
// PASS lines were most of a local run's output (~10 thousand tokens for an
// agent, 01/12/2026). CI keeps them: they show where a stuck run stopped.
const MOSTRAR_PASS = Boolean(process.env.CI || process.env.E2E_VERBOSE || HEADED);

async function openPage() {
  const launchOpts = { slowMo: HEADED ? 300 : 0 };
  if (HEADED) {
    launchOpts.headless = false;
    launchOpts.args = ["--start-maximized"];
  }
  const browser = await chromium.launch(launchOpts);
  const context = await browser.newContext(HEADED ? { viewport: null } : {});
  // The arte's "Gerenciar" panel starts closed; the specs edit through it, so they start with it open
  // (the closed default has its own test in artes-arquivos.spec.js).
  // Once per tab (sessionStorage survives a reload): a spec that clears it to test the default keeps it cleared.
  await context.addInitScript(() => {
    if (sessionStorage.getItem("neajud.e2e-gerenciar")) return;
    sessionStorage.setItem("neajud.e2e-gerenciar", "1");
    localStorage.setItem("neajud.gerenciar-aberto", "1");
  });
  const page = await context.newPage();
  return { browser, page };
}

// Collects console errors for the summary; echoes batch-select debug lines.
function watchConsole(page) {
  const consoleErrors = [];
  page.on("console", (msg) => {
    if (msg.type() === "error") consoleErrors.push(msg.text());
    if (msg.text().includes("[batch-select]")) console.log(`  [BROWSER] ${msg.text()}`);
  });
  page.on("pageerror", (err) => consoleErrors.push(`PAGE ERROR: ${err.message}`));
  page.on("dialog", async (dialog) => {
    await dialog.accept();
  });
  return consoleErrors;
}

function makeTest(counts) {
  return async function test(name, fn) {
    try {
      await fn();
      if (MOSTRAR_PASS) console.log(`  PASS  ${name}`);
      counts.passed++;
    } catch (err) {
      console.log(`  FAIL  ${name}`);
      console.error(`        ${err.message}`);
      counts.failed++;
    }
  };
}

function printSummary(counts, consoleErrors) {
  const total = counts.passed + counts.failed;
  console.log(`\nResults: ${counts.passed} passed, ${counts.failed} failed, ${total} total\n`);
  if (consoleErrors.length === 0) return;
  console.log("Console errors:");
  for (const err of [...new Set(consoleErrors)].slice(0, 10)) console.log(`  ${err}`);
  console.log("");
}

// consoleErrors is the live array the summary prints; a spec may inspect or
// clear it (movimentos asserts a page loads with none).
// Every spec starts signed in (e2e/support/sessao.js); pass { entrar: false }
// to start signed out (autenticacao.spec.js tests sign-in itself).
// Usage: runSpec("Arquivos E2E: upload", async ({ page, test }) => { await test("…", async () => {…}); });
function runSpec(title, body, { entrar: comLogin = true } = {}) {
  (async () => {
    const { browser, page } = await openPage();
    const consoleErrors = watchConsole(page);
    const counts = { passed: 0, failed: 0 };
    console.log(`\n${title}\n`);
    if (comLogin) await entrar(page, BASE_URL);
    await body({ page, test: makeTest(counts), consoleErrors });
    printSummary(counts, consoleErrors);
    await browser.close();
    process.exit(counts.failed > 0 ? 1 : 0);
  })().catch((err) => {
    console.error("Fatal:", err);
    process.exit(1);
  });
}

module.exports = { BASE_URL, HEADED, runSpec };
