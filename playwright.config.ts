import { defineConfig, devices } from "@playwright/test";

export default defineConfig({
  testDir: "./e2e",
  fullyParallel: true,
  webServer: {
    // `mise run dev` を挟むと、テスト後にmiseだけが止まって開発サーバーが残り、
    // Linux(CI)ではPlaywrightがその終了を待ち続ける。
    command: "bun run dev",
    cwd: "packages/app",
    url: "http://localhost:5173",
    reuseExistingServer: false,
    timeout: 30_000,
  },
  use: {
    baseURL: "http://localhost:5173",
  },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
});
