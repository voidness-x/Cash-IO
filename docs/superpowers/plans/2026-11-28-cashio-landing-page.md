# Cash-IO Interactive Landing Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a single-page, scroll-animated Svelte 5 + Rsbuild (zero Vite) introduction and APK distribution website for Cash-IO in `site/`, featuring an interactive scroll-pinned phone mockup with a guided cursor, live theme switching across all 8 Cash-IO presets (defaulting to Lavender Obsidian), animated tech-stack showcase, live GitHub Releases APK downloads (Universal + ARM64 with SHA-256 verification), and Vercel + Cloudflare subdomain deployment.

**Architecture:** Co-located static SPA under `d:\CashIO\site\` built with Rust-based Rsbuild (`@rsbuild/core` + `@rsbuild/plugin-svelte`) and Tailwind CSS v4. Pure TypeScript logic modules (theme engine, GitHub Releases client, phone cursor state machine) are unit-tested with Node's native `node:test` runner via `tsx` (zero Vite/Vitest), while rendered Svelte 5 components, scroll choreography, theme parity, and accessibility are verified end-to-end with Playwright.

**Tech Stack:** Rsbuild (Rspack, Rust-based), Svelte 5 (Runes + `svelte/motion` + `svelte/transition`), TypeScript, Tailwind CSS v4, GSAP + ScrollTrigger, `node:test` + `tsx`, Playwright, Vercel Static Hosting, Cloudflare DNS (`CNAME`).

**Spec:** [2026-11-28-cashio-landing-page-design.md](file:///d:/CashIO/docs/superpowers/specs/2026-11-28-cashio-landing-page-design.md)

---

## Global Constraints

- **Zero Vite:** `vite`, `@sveltejs/kit`, and `vitest` MUST NOT appear anywhere in `site/package.json` or `site/package-lock.json`.
- **Monorepo Isolation:** Root `vercel.json`, `web/`, `pubspec.yaml`, and `.github/workflows/ci.yml` MUST NOT be modified.
- **Default Theme Parity:** Default theme MUST be `indigo_obsidian` (**Lavender Obsidian**): `#0B0F17` canvas, `#161D2B` surface, `#222C40` elevated surface, `#9D8DF1` accent, `#C4B5FD` accent-light, `#7C6AE6` accent-dark; typography **Space Grotesk** (headings/buttons/wordmark) + **Mukta** (body); 10–22px luxury radii.
- **All 8 Presets + Light/Dark:** `indigo_obsidian`, `cyber_teal_original`, `emerald_vault`, `ocean_sapphire`, `solar_amber`, `royal_amethyst`, `rose_quartz`, `midnight_mono` copied verbatim from `lib/core/theme/theme_controller.dart`.
- **100% Static APK Fetching:** Client-side `GET https://api.github.com/repos/voidness-x/Cash-IO/releases/latest` only; Universal (`cashio-<tag>-android.apk`) + ARM64 (`cashio-<tag>-android-arm64.apk`) toggle; SHA-256 read from GitHub API `asset.digest` (`sha256:...`) with direct `SHA256SUMS.txt` fallback link and static fallback to `https://github.com/voidness-x/Cash-IO/releases/latest`.
- **Zero Telemetry:** No analytics, tracking pixels, or external APIs beyond GitHub Releases and fonts.
- **Motion & Accessibility:** All animations (`VaultOMark`, cursor glide, GSAP ScrollTrigger) MUST respect `prefers-reduced-motion: reduce`; interactive controls must be keyboard accessible.
- **Strict TDD:** Every task writes a failing test first, verifies it fails, writes minimal code to pass, verifies it passes, and commits.

---

## Installed Skills Orchestration Map

Every installed workspace skill (`.agents/skills/` — all 10) and `superpowers` skill is explicitly scheduled across the phases below:

| Phase | Workspace Skills (`.agents/skills/`) | Superpowers Skills |
|---|---|---|
| **Phase 0: Isolation & C4 Architecture** | `c4-architecture` | `superpowers:using-git-worktrees`, `superpowers:writing-plans` |
| **Phase 1: Rsbuild + Svelte 5 + Theme System** | `tailwind-patterns`, `ui-ux-pro-max`, `test-driven-development` | `superpowers:test-driven-development` |
| **Phase 2: GitHub Releases Client & API Security** | `api-design-principles`, `api-security-best-practices`, `test-driven-development` | `superpowers:test-driven-development` |
| **Phase 3: Interactive Phone Mockup & Cursor Engine** | `ui-ux-pro-max`, `tailwind-patterns`, `test-driven-development` | `superpowers:test-driven-development`, `superpowers:dispatching-parallel-agents` |
| **Phase 4: Full Landing Page & Tech Stack Showcase** | `ui-ux-pro-max`, `tailwind-patterns`, `test-driven-development` | `superpowers:test-driven-development`, `superpowers:dispatching-parallel-agents` |
| **Phase 5: Performance, Security Audit, CI/DNS & Verification** | `web-performance-optimization`, `application-performance-performance-optimization` (`code-optimization`), `security-auditor`, `systematic-debugging` | `superpowers:systematic-debugging`, `superpowers:requesting-code-review`, `superpowers:receiving-code-review`, `superpowers:verification-before-completion`, `superpowers:finishing-a-development-branch` |

---

## Review Focus

1. **GitHub API rate limit / offline / missing `asset.digest`:** If `api.github.com` returns 403/500, times out, or omits `digest` on an asset, the Download Hub must never crash or show `undefined`; it must fall back cleanly to `https://github.com/voidness-x/Cash-IO/releases/latest` and show the `SHA256SUMS.txt` link. *(Pinned in Task 4)*
2. **Untrusted / spoofed download URLs in API response:** Any `browser_download_url` not matching `https://github.com/voidness-x/Cash-IO/releases/download/...` or malformed `digest` not matching `^sha256:[a-f0-9]{64}$` must be rejected by the parser. *(Pinned in Task 4)*
3. **ScrollTrigger vs. user interactive takeover conflict:** Scrolling while the user is manually tapping inside the phone mockup must not hijack the active tab back until the user clicks "Resume demo". *(Pinned in Task 5 & Task 6)*
4. **`prefers-reduced-motion: reduce` compliance:** When reduced motion is enabled, the guided cursor must snap without spring oscillation, `VaultOMark` must not spin, and ScrollTrigger reveals must render immediately without trapping content at `opacity: 0`. *(Pinned in Task 5 & Task 10)*
5. **Corrupt `localStorage` theme state:** Invalid JSON or an unknown `presetId` in `localStorage` must silently fall back to `indigo_obsidian` dark mode without throwing. *(Pinned in Task 3)*

---

## File Structure Map

```text
.github/workflows/
  site_ci.yml                             # Path-filtered CI for site/** (unit, build, E2E, zero-Vite guard, audit)
site/
  package.json                            # Rsbuild + Svelte 5 + Tailwind v4 + GSAP + tsx + Playwright (ZERO Vite)
  tsconfig.json                           # Strict TypeScript config
  rsbuild.config.ts                       # Rust Rspack/Rsbuild Svelte 5 + CSS/font config
  playwright.config.ts                    # Desktop/Tablet/Mobile E2E + reduced-motion matrix
  vercel.json                             # Static build + strict CSP/HSTS/security headers
  index.html                              # Semantic HTML shell + Space Grotesk & Mukta fonts + OG metadata
  docs/
    C4_ARCHITECTURE.md                    # C4 Context + Container architecture diagram
    DEPLOYMENT_DNS.md                     # Vercel Root Directory, Ignored Build Step, Cloudflare CNAME runbook
  src/
    index.ts                              # Mounts App.svelte
    app.css                               # Tailwind v4 @import + @theme semantic CSS custom properties
    App.svelte                            # Main scrollable showcase page shell
    lib/
      theme/
        presets.ts                        # All 8 Cash-IO presets verbatim from theme_controller.dart
        themeStore.svelte.ts              # Reactive Svelte 5 theme/mode store + safe localStorage persistence
      releases/
        githubReleases.ts                 # Typed GitHub Releases client, origin pinning, digest validator, cache, fallback
      demo/
        demoScript.ts                     # 5-chapter script, cursor coordinates, guided/interactive state machine
        sampleData.ts                     # Zero-sum double-entry sample balances, wallets, budgets, insights, vaults
    components/
      brand/
        CashIOLogo.svelte                 # CASH-IO wordmark (Space Grotesk w800, accent O)
        VaultOMark.svelte                 # Spinning 270°+60° SVG vault ring (respects reduced motion)
      layout/
        Navbar.svelte                     # Sticky frosted glass navbar + anchors + ThemeSwitcher + Download CTA
        ThemeSwitcher.svelte              # Popover for 8 presets + Dark/Light toggle
        Footer.svelte                     # MIT license, repo, SECURITY.md, zero-telemetry badge
      sections/
        HeroSection.svelte                # Headline, live release pill, Download + Watch Demo CTAs
        PhoneShowcaseSection.svelte       # Scroll-pinned desktop / stacked mobile GSAP ScrollTrigger wrapper
        TechStackSection.svelte           # Animated Flutter/Dart, Rust, SQLite, Shorebird, GitHub Actions pipeline
        SecuritySection.svelte            # Double-entry invariant, BIP-39, 5-strike lockout, .cashio.bak visual
        DownloadSection.svelte            # Universal/ARM64 toggle, live size, copyable SHA-256, sideload steps
      phone/
        PhoneMockup.svelte                # High-fidelity bezel, status bar, screen host, GuidedCursor, Resume pill
        FloatingNavDock.svelte            # Exact 5-tab frosted pill dock (Wallets, Budgets, Home/VaultOMark, Insights, Settings)
        GuidedCursor.svelte               # Svelte 5 Spring pointer + tap ripple overlay
        screens/
          HomeScreen.svelte               # Net Worth, Income/Expense pills, sparkline, balanced postings
          WalletsScreen.svelte            # Multi-currency USD/EUR/IQD accounts + vault isolation badge
          BudgetsScreen.svelte            # 50/30/20 bars, locked goal vault switch, round-up simulator
          InsightsScreen.svelte           # Runway adequacy tier, velocity spike alert, zero-telemetry badge
          SettingsScreen.svelte           # Vault switcher, synced Theme Studio preview, signed OTA status
  tests/
    unit/
      zeroVite.test.ts                    # Asserts zero vite/vitest/@sveltejs/kit in package.json & lockfile
      presets.test.ts                     # Verifies exact hex parity with theme_controller.dart
      themeStore.test.ts                  # Default preset, switching, Light/Dark, corrupt localStorage fallback
      githubReleases.test.ts              # Parsing Universal/ARM64, digest validation, origin pinning, fallback
      demoScript.test.ts                  # Guided vs interactive takeover, reduced-motion snap, chapter sync
    e2e/
      landing.spec.ts                     # Full page render, theme switcher sync, phone interaction, APK toggle, a11y
```

---

## Phase 0: Workspace Isolation & C4 Architecture

**Skills to invoke:** `superpowers:using-git-worktrees`, `c4-architecture`

### Task 1: Create Isolated Worktree & C4 Architecture Document

**Files:**
- Create: `site/docs/C4_ARCHITECTURE.md`

**Interfaces:**
- Consumes: `docs/superpowers/specs/2026-11-28-cashio-landing-page-design.md`
- Produces: Isolated git worktree branch `feat/cashio-landing-site` and C4 Context + Container diagrams (`site/docs/C4_ARCHITECTURE.md`) documenting Visitor → Cloudflare DNS (`CNAME`) → Vercel Static CDN (`site/dist`) → GitHub Releases API (`api.github.com`) & APK downloads (`github.com`).

- [ ] **Step 1: Create isolated git worktree**
  Invoke `superpowers:using-git-worktrees` to branch `feat/cashio-landing-site` cleanly without touching existing working-tree state.
- [ ] **Step 2: Author `site/docs/C4_ARCHITECTURE.md`**
  Invoke `c4-architecture` to produce Mermaid C4 Context and Container diagrams mapping the static Rsbuild/Svelte 5 SPA, Cloudflare subdomain CNAME, separate Vercel project boundary (isolated from root Flutter Web `vercel.json`), and read-only GitHub Releases API integration.
- [ ] **Step 3: Verify root files untouched and commit**
  Run: `git status --short`
  Expected: Only `site/docs/C4_ARCHITECTURE.md` added.
  ```bash
  git add site/docs/C4_ARCHITECTURE.md
  git commit -m "docs(site): add C4 architecture specification for Cash-IO landing page"
  ```

---

## Phase 1: Rsbuild + Svelte 5 Foundation, Design Tokens & Theme System (TDD)

**Skills to invoke:** `tailwind-patterns`, `ui-ux-pro-max`, `test-driven-development` (`superpowers:test-driven-development`)

### Task 2: Scaffold Zero-Vite Rsbuild + Svelte 5 + Tailwind CSS v4 Project

**Files:**
- Create: `site/package.json`
- Create: `site/tsconfig.json`
- Create: `site/rsbuild.config.ts`
- Create: `site/index.html`
- Create: `site/src/app.css`
- Create: `site/src/index.ts`
- Create: `site/src/App.svelte`
- Test: `site/tests/unit/zeroVite.test.ts`

**Interfaces:**
- Consumes: None
- Produces: Working `npm run dev`, `npm run build` (`site/dist`), `npm run test:unit` (`node --import tsx --test tests/unit/*.test.ts`), Tailwind CSS v4 CSS-first `@theme` tokens in `site/src/app.css`.

- [ ] **Step 1: Write failing zero-Vite guard test**
  Create `site/tests/unit/zeroVite.test.ts`:
  ```ts
  import test from 'node:test';
  import assert from 'node:assert/strict';
  import { readFileSync } from 'node:fs';

  test('site/package.json contains zero Vite dependencies', () => {
    const pkg = JSON.parse(readFileSync(new URL('../../package.json', import.meta.url), 'utf8'));
    const allDeps = { ...pkg.dependencies, ...pkg.devDependencies };
    for (const forbidden of ['vite', 'vitest', '@sveltejs/kit', '@sveltejs/vite-plugin-svelte']) {
      assert.equal(forbidden in allDeps, false, `Forbidden Vite package found: ${forbidden}`);
    }
    assert.ok('@rsbuild/core' in allDeps, 'Expected @rsbuild/core');
    assert.ok('@rsbuild/plugin-svelte' in allDeps, 'Expected @rsbuild/plugin-svelte');
    assert.ok('svelte' in allDeps, 'Expected svelte');
  });
  ```
- [ ] **Step 2: Run test to verify it fails**
  Run: `cd site && node --import tsx --test tests/unit/zeroVite.test.ts`
  Expected: FAIL (`ENOENT` on `package.json`).
- [ ] **Step 3: Create `site/package.json`, `site/tsconfig.json`, `site/rsbuild.config.ts`, `site/index.html`, `site/src/app.css`, `site/src/index.ts`, minimal `site/src/App.svelte`, and install dependencies**
  Invoke `tailwind-patterns` for Tailwind CSS v4 `@import "tailwindcss";` + `@theme` custom properties (`--color-bg-primary`, `--color-bg-surface`, `--color-bg-elevated`, `--color-accent`, `--color-accent-light`, `--color-accent-dark`, `--font-display: 'Space Grotesk'`, `--font-sans: 'Mukta'`).
  Dependencies: `svelte` (^5), `gsap`, devDependencies: `@rsbuild/core`, `@rsbuild/plugin-svelte`, `tailwindcss` (^4), `@tailwindcss/postcss`, `postcss`, `typescript`, `tsx`, `@playwright/test`.
- [ ] **Step 4: Run unit test and production build to verify pass**
  Run: `cd site && npm run test:unit && npm run build`
  Expected: `zeroVite.test.ts` PASS, `site/dist/index.html` generated cleanly.
- [ ] **Step 5: Commit**
  ```bash
  git add site/
  git commit -m "chore(site): scaffold Rsbuild + Svelte 5 + Tailwind v4 project without Vite"
  ```

---

### Task 3: Cash-IO 8-Preset Theme Registry & Reactive Theme Store (TDD)

**Files:**
- Create: `site/src/lib/theme/presets.ts`
- Create: `site/src/lib/theme/themeStore.svelte.ts`
- Test: `site/tests/unit/presets.test.ts`
- Test: `site/tests/unit/themeStore.test.ts`

**Interfaces:**
- Consumes: Exact hex tokens from `lib/core/theme/theme_controller.dart` and `lib/core/theme/tokens.dart`
- Produces:
  - `export interface CashIOThemePreset { id: string; name: string; tagline: string; accent: string; accentLight: string; accentDark: string; darkBg: string; darkSurface: string; darkSurfaceElevated: string; lightBg: string; lightSurface: string; lightSurfaceElevated: string; }`
  - `export const DEFAULT_PRESET_ID = 'indigo_obsidian'`
  - `export const CASHIO_PRESETS: readonly CashIOThemePreset[]` (length 8)
  - `export function createThemeController(storage?: Storage): { readonly preset: CashIOThemePreset; readonly mode: 'dark' | 'light'; selectPreset(id: string): void; setMode(mode: 'dark' | 'light'): void; reset(): void; toCssVars(): Record<string, string>; }`

- [ ] **Step 1: Write failing unit tests for presets and theme store**
  Create `site/tests/unit/presets.test.ts` asserting:
  - `CASHIO_PRESETS.length === 8`
  - First preset is `indigo_obsidian` (`#0B0F17`, `#161D2B`, `#222C40`, `#9D8DF1`, `#C4B5FD`, `#7C6AE6`)
  - All 8 IDs (`indigo_obsidian`, `cyber_teal_original`, `emerald_vault`, `ocean_sapphire`, `solar_amber`, `royal_amethyst`, `rose_quartz`, `midnight_mono`) present with valid 6-digit hex codes.
  Create `site/tests/unit/themeStore.test.ts` asserting:
  - Defaults to `indigo_obsidian` + `'dark'`
  - `selectPreset('emerald_vault')` updates `preset` and persists to mock `Storage`
  - `setMode('light')` updates `toCssVars()['--bg-primary']` to `#EAEAEA`
  - **Review Focus #5:** Corrupt JSON (`"{bad json"`) or unknown `presetId` in `Storage` silently falls back to `indigo_obsidian` dark without throwing.
- [ ] **Step 2: Run tests to verify they fail**
  Run: `cd site && node --import tsx --test tests/unit/presets.test.ts tests/unit/themeStore.test.ts`
  Expected: FAIL (`Cannot find module`).
- [ ] **Step 3: Implement `presets.ts` and `themeStore.svelte.ts`**
  Invoke `ui-ux-pro-max` to verify accessible contrast tokens for both dark obsidian and light `#EAEAEA` modes across all 8 presets.
- [ ] **Step 4: Run tests to verify pass**
  Run: `cd site && npm run test:unit`
  Expected: All unit tests PASS.
- [ ] **Step 5: Commit**
  ```bash
  git add site/src/lib/theme/ site/tests/unit/presets.test.ts site/tests/unit/themeStore.test.ts
  git commit -m "feat(site): add 8 Cash-IO theme presets and reactive theme store"
  ```

---

## Phase 2: GitHub Releases Client & Security Hardening (TDD)

**Skills to invoke:** `api-design-principles`, `api-security-best-practices`, `test-driven-development` (`superpowers:test-driven-development`)

### Task 4: Hardened GitHub Releases Client, SHA-256 Digest Parser & Vercel Security Headers (TDD)

**Files:**
- Create: `site/src/lib/releases/githubReleases.ts`
- Create: `site/vercel.json`
- Test: `site/tests/unit/githubReleases.test.ts`

**Interfaces:**
- Consumes: GitHub Releases REST API v3 schema (`https://api.github.com/repos/voidness-x/Cash-IO/releases/latest`)
- Produces:
  - `export type ApkVariant = 'universal' | 'arm64'`
  - `export interface ApkArtifact { variant: ApkVariant; label: string; filename: string; downloadUrl: string; sizeBytes: number; sha256: string | null; }`
  - `export interface ReleaseInfo { tag: string; publishedAt: string; releaseUrl: string; checksumsUrl: string | null; artifacts: Partial<Record<ApkVariant, ApkArtifact>>; isFallback: boolean; }`
  - `export function parseGitHubRelease(raw: unknown): ReleaseInfo`
  - `export function fetchLatestRelease(options?: { fetchFn?: typeof fetch; storage?: Storage; timeoutMs?: number }): Promise<ReleaseInfo>`

- [ ] **Step 1: Write failing tests for release parser, origin pinning, digest validation, caching, and fallback**
  Create `site/tests/unit/githubReleases.test.ts` asserting:
  - Extracts `cashio-v3.3.0-android.apk` as `universal` and `cashio-v3.3.0-android-arm64.apk` as `arm64`, plus `SHA256SUMS.txt` as `checksumsUrl`.
  - Strips `sha256:` prefix from valid `asset.digest` (`^sha256:[a-f0-9]{64}$`) and sets `sha256: null` when `digest` is missing or malformed (**Review Focus #1 & #2**).
  - Rejects any `browser_download_url` not starting with `https://github.com/voidness-x/Cash-IO/releases/download/` (**Review Focus #2**).
  - Returns cached `ReleaseInfo` from `sessionStorage` when fresh (< 10 min TTL).
  - Returns `isFallback: true` with `releaseUrl: 'https://github.com/voidness-x/Cash-IO/releases/latest'` on HTTP 403/500, network error, or timeout (**Review Focus #1**).
- [ ] **Step 2: Run test to verify it fails**
  Run: `cd site && node --import tsx --test tests/unit/githubReleases.test.ts`
  Expected: FAIL (`Cannot find module`).
- [ ] **Step 3: Implement `site/src/lib/releases/githubReleases.ts` and `site/vercel.json`**
  Invoke `api-design-principles` for typed DTOs, AbortController timeout (5s), and sessionStorage TTL caching.
  Invoke `api-security-best-practices` for strict origin pinning, digest regex validation, and `site/vercel.json` headers (`Content-Security-Policy` restricting `connect-src 'self' https://api.github.com`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Strict-Transport-Security`, `Permissions-Policy`).
- [ ] **Step 4: Run tests to verify pass**
  Run: `cd site && npm run test:unit`
  Expected: All unit tests PASS.
- [ ] **Step 5: Commit**
  ```bash
  git add site/src/lib/releases/ site/vercel.json site/tests/unit/githubReleases.test.ts
  git commit -m "feat(site): add hardened GitHub Releases APK client and Vercel security headers"
  ```

---

## Phase 3: Interactive Phone Mockup & Guided Cursor Engine (TDD)

**Skills to invoke:** `ui-ux-pro-max`, `tailwind-patterns`, `test-driven-development`, `superpowers:dispatching-parallel-agents`

### Task 5: Guided Cursor State Machine & Zero-Sum Sample Data (TDD)

**Files:**
- Create: `site/src/lib/demo/demoScript.ts`
- Create: `site/src/lib/demo/sampleData.ts`
- Test: `site/tests/unit/demoScript.test.ts`

**Interfaces:**
- Consumes: None
- Produces:
  - `export type PhoneTabId = 'wallets' | 'budgets' | 'home' | 'insights' | 'settings'`
  - `export interface DemoChapter { id: PhoneTabId; title: string; subtitle: string; description: string; cursorPath: Array<{ x: number; y: number; action?: 'tap' | 'hover'; target?: string; delayMs: number }>; }`
  - `export const DEMO_CHAPTERS: readonly DemoChapter[]` (5 chapters matching Cash-IO's 5-tab dock)
  - `export function createDemoController(options?: { reducedMotion?: boolean }): { readonly mode: 'guided' | 'interactive'; readonly activeTab: PhoneTabId; readonly cursor: { x: number; y: number; tapping: boolean; visible: boolean }; setChapter(tab: PhoneTabId): void; onUserInteract(tab?: PhoneTabId): void; resumeGuided(): void; }`
  - `export const SAMPLE_LEDGER_DATA` (verified $\sum \text{postings} = 0$ sample entries across `USD`, `EUR`, `IQD`)

- [ ] **Step 1: Write failing tests for cursor state machine and zero-sum sample ledger**
  Create `site/tests/unit/demoScript.test.ts` asserting:
  - `DEMO_CHAPTERS` has 5 entries covering `home`, `wallets`, `budgets`, `insights`, `settings`.
  - Calling `onUserInteract('budgets')` immediately transitions `mode` to `'interactive'`, hides cursor (`visible: false`), and sets `activeTab` to `'budgets'`.
  - **Review Focus #3:** Subsequent `setChapter('insights')` scroll events while `mode === 'interactive'` do NOT override `activeTab` until `resumeGuided()` is called.
  - **Review Focus #4:** When `reducedMotion: true`, `cursor` coordinates snap directly with zero tap-animation delay.
  - Every sample transaction in `SAMPLE_LEDGER_DATA.transactions` satisfies $\sum \text{postings} = 0$ in integer minor units.
- [ ] **Step 2: Run test to verify it fails**
  Run: `cd site && node --import tsx --test tests/unit/demoScript.test.ts`
  Expected: FAIL (`Cannot find module`).
- [ ] **Step 3: Implement `demoScript.ts` and `sampleData.ts`**
- [ ] **Step 4: Run tests to verify pass**
  Run: `cd site && npm run test:unit`
  Expected: All unit tests PASS.
- [ ] **Step 5: Commit**
  ```bash
  git add site/src/lib/demo/ site/tests/unit/demoScript.test.ts
  git commit -m "feat(site): add guided cursor state machine and zero-sum sample ledger data"
  ```

---

### Task 6: Brand Marks, Phone Bezel, 5-Tab Floating Dock & 5 Interactive Cash-IO Screens

*(Note: The 5 screen components under `site/src/components/phone/screens/` are independent and can be authored concurrently via `superpowers:dispatching-parallel-agents`.)*

**Files:**
- Create: `site/src/components/brand/CashIOLogo.svelte`
- Create: `site/src/components/brand/VaultOMark.svelte`
- Create: `site/src/components/phone/FloatingNavDock.svelte`
- Create: `site/src/components/phone/GuidedCursor.svelte`
- Create: `site/src/components/phone/screens/HomeScreen.svelte`
- Create: `site/src/components/phone/screens/WalletsScreen.svelte`
- Create: `site/src/components/phone/screens/BudgetsScreen.svelte`
- Create: `site/src/components/phone/screens/InsightsScreen.svelte`
- Create: `site/src/components/phone/screens/SettingsScreen.svelte`
- Create: `site/src/components/phone/PhoneMockup.svelte`
- Create: `site/playwright.config.ts`
- Test: `site/tests/e2e/phoneMockup.spec.ts`

**Interfaces:**
- Consumes: `themeStore.svelte.ts`, `demoScript.ts`, `sampleData.ts`
- Produces:
  - `CashIOLogo.svelte` (`props: { size?: 'sm' | 'md' | 'lg'; showSubtitle?: boolean }`)
  - `VaultOMark.svelte` (`props: { size?: number; animate?: boolean }`)
  - `PhoneMockup.svelte` (`props: { controller: ReturnType<typeof createDemoController>; theme: ReturnType<typeof createThemeController> }`)

- [ ] **Step 1: Configure Playwright and write failing E2E test for phone mockup interaction**
  Create `site/playwright.config.ts` (webServer running `npm run preview`, desktop `1440x900` + mobile `390x844`).
  Create `site/tests/e2e/phoneMockup.spec.ts` asserting:
  - 5-tab floating pill dock renders `Wallets`, `Budgets`, `Home`, `Insights`, `Settings`.
  - Clicking `Wallets` pauses guided cursor, displays `Resume demo` pill, and renders multi-currency wallets (`USD`, `EUR`, `IQD`).
  - Clicking `Budgets` lets user toggle the Locked Goal Vault switch interactively.
  - Clicking `Resume demo` restores guided cursor overlay.
- [ ] **Step 2: Run Playwright test to verify it fails**
  Run: `cd site && npx playwright test tests/e2e/phoneMockup.spec.ts`
  Expected: FAIL (elements not found on minimal `App.svelte`).
- [ ] **Step 3: Implement brand components, 5-tab floating dock, spring cursor, 5 Cash-IO screens, and `PhoneMockup.svelte`**
  Invoke `ui-ux-pro-max` and `tailwind-patterns` to faithfully replicate `MainScaffold` (detached frosted floating pill dock, pop-up fade + scale `0.955 -> 1.0` screen transitions, `VaultOMark` in center Home tab, Obsidian luxury cards). Mount `PhoneMockup` inside `App.svelte`.
- [ ] **Step 4: Run Playwright test to verify pass**
  Run: `cd site && npx playwright test tests/e2e/phoneMockup.spec.ts`
  Expected: PASS on desktop and mobile projects.
- [ ] **Step 5: Commit**
  ```bash
  git add site/src/components/brand/ site/src/components/phone/ site/playwright.config.ts site/tests/e2e/phoneMockup.spec.ts site/src/App.svelte
  git commit -m "feat(site): build interactive Cash-IO phone mockup with 5-tab dock and guided cursor"
  ```

---

## Phase 4: Full Scrollable Landing Page, Theme Switcher & Tech Stack Showcase (TDD)

**Skills to invoke:** `ui-ux-pro-max`, `tailwind-patterns`, `test-driven-development`, `superpowers:dispatching-parallel-agents`

### Task 7: Sticky Navbar, 8-Preset Theme Switcher & Hero Section (TDD)

**Files:**
- Create: `site/src/components/layout/Navbar.svelte`
- Create: `site/src/components/layout/ThemeSwitcher.svelte`
- Create: `site/src/components/sections/HeroSection.svelte`
- Test: `site/tests/e2e/heroAndTheme.spec.ts`

**Interfaces:**
- Consumes: `themeStore.svelte.ts`, `githubReleases.ts`, `CashIOLogo.svelte`, `VaultOMark.svelte`
- Produces: Sticky frosted navbar, accessible Theme Switcher popover syncing all 8 presets + Dark/Light across page and phone mockup, Hero with live release badge + Download & Watch Demo CTAs.

- [ ] **Step 1: Write failing E2E test for default Lavender Obsidian theme, live preset switching, and Hero CTAs**
  Create `site/tests/e2e/heroAndTheme.spec.ts` asserting:
  - Initial `--bg-primary` resolves to `#0B0F17` and `--accent` to `#9D8DF1`.
  - Opening Theme Switcher and selecting `Emerald Vault` updates `--accent` to `#10B981` on both `document.documentElement` and the phone mockup.
  - Toggling Light mode updates `--bg-primary` to `#EAEAEA`.
  - Hero displays `CASH-IO` wordmark, release version pill, and `Download Latest APK` CTA.
- [ ] **Step 2: Run test to verify it fails**
  Run: `cd site && npx playwright test tests/e2e/heroAndTheme.spec.ts`
  Expected: FAIL.
- [ ] **Step 3: Implement `Navbar.svelte`, `ThemeSwitcher.svelte`, `HeroSection.svelte` and wire into `App.svelte`**
  Invoke `ui-ux-pro-max` and `tailwind-patterns`.
- [ ] **Step 4: Run test to verify pass**
  Run: `cd site && npx playwright test tests/e2e/heroAndTheme.spec.ts`
  Expected: PASS.
- [ ] **Step 5: Commit**
  ```bash
  git add site/src/components/layout/ site/src/components/sections/HeroSection.svelte site/src/App.svelte site/tests/e2e/heroAndTheme.spec.ts
  git commit -m "feat(site): add frosted navbar, 8-preset theme switcher, and hero section"
  ```

---

### Task 8: Scroll-Pinned Phone Choreography, Animated Tech Stack, Security Architecture & Download Hub (TDD)

*(Note: `TechStackSection.svelte`, `SecuritySection.svelte`, and `DownloadSection.svelte` have disjoint file ownership and can be built in parallel via `superpowers:dispatching-parallel-agents`.)*

**Files:**
- Create: `site/src/components/sections/PhoneShowcaseSection.svelte`
- Create: `site/src/components/sections/TechStackSection.svelte`
- Create: `site/src/components/sections/SecuritySection.svelte`
- Create: `site/src/components/sections/DownloadSection.svelte`
- Create: `site/src/components/layout/Footer.svelte`
- Modify: `site/src/App.svelte`
- Test: `site/tests/e2e/landing.spec.ts`

**Interfaces:**
- Consumes: `PhoneMockup.svelte`, `demoScript.ts`, `githubReleases.ts`, `themeStore.svelte.ts`
- Produces: Complete scrollable single-page showcase with GSAP ScrollTrigger pinning on desktop (`>= 1024px`), animated Flutter/Dart + Rust + SQLite + Shorebird + GitHub Actions showcase, zero-knowledge/double-entry security breakdown, Universal/ARM64 APK Download Hub with copyable SHA-256 + `SHA256SUMS.txt` link + Android sideload guide, and Footer.

- [ ] **Step 1: Write failing end-to-end test covering all sections, scroll chapters, and Universal/ARM64 APK toggle**
  Create `site/tests/e2e/landing.spec.ts` (mocking `api.github.com/repos/voidness-x/Cash-IO/releases/latest` via `page.route`) asserting:
  - Scrolling through `#demo` chapters updates active chapter highlight cleanly without console errors.
  - `#stack` renders all 5 tools: `Flutter`, `Rust`, `SQLite`, `Shorebird`, `GitHub Actions`.
  - `#security` renders zero-sum double-entry invariant, BIP-39 recovery, 5-strike lockout, and `.cashio.bak` rollback cards.
  - `#download` defaults to `Universal (Recommended)`, displays mocked version + file size + copyable SHA-256; switching to `ARM64 (Slim 64-bit)` updates download `href`, size, and SHA-256 live.
  - Fallback route test (HTTP 403 from GitHub API) still renders working fallback download link to `https://github.com/voidness-x/Cash-IO/releases/latest` without errors.
- [ ] **Step 2: Run test to verify it fails**
  Run: `cd site && npx playwright test tests/e2e/landing.spec.ts`
  Expected: FAIL.
- [ ] **Step 3: Implement `PhoneShowcaseSection.svelte` (GSAP ScrollTrigger with `matchMedia` cleanup + reduced-motion bypass), `TechStackSection.svelte`, `SecuritySection.svelte`, `DownloadSection.svelte`, `Footer.svelte`, and compose in `App.svelte`**
  Invoke `ui-ux-pro-max` and `tailwind-patterns`.
- [ ] **Step 4: Run full Playwright suite to verify pass**
  Run: `cd site && npx playwright test`
  Expected: All E2E specs PASS on desktop & mobile viewports.
- [ ] **Step 5: Commit**
  ```bash
  git add site/src/components/ site/src/App.svelte site/tests/e2e/landing.spec.ts
  git commit -m "feat(site): complete scroll-pinned phone showcase, tech stack, security, and APK download hub"
  ```

---

## Phase 5: Performance, Security Audit, CI/DNS Runbook & Final Verification

**Skills to invoke:** `web-performance-optimization`, `application-performance-performance-optimization` (`code-optimization`), `security-auditor`, `systematic-debugging`, `superpowers:requesting-code-review`, `superpowers:receiving-code-review`, `superpowers:verification-before-completion`, `superpowers:finishing-a-development-branch`

### Task 9: CI Workflow & Vercel + Cloudflare Subdomain DNS Runbook

**Files:**
- Create: `.github/workflows/site_ci.yml`
- Create: `site/docs/DEPLOYMENT_DNS.md`

**Interfaces:**
- Consumes: `site/package.json`, `site/vercel.json`
- Produces: Path-filtered GitHub Actions workflow (`paths: ['site/**']`) + exact step-by-step Vercel separate-project & Cloudflare subdomain `CNAME` setup guide.

- [ ] **Step 1: Author `.github/workflows/site_ci.yml`**
  Triggers on push/PR touching `site/**`; runs `npm ci`, `npm run test:unit` (including zero-Vite guard), `npm run build`, `npx playwright test`, and `npm audit --audit-level=high`.
- [ ] **Step 2: Author `site/docs/DEPLOYMENT_DNS.md`**
  Include exact steps for:
  1. Creating a second Vercel project linked to `voidness-x/Cash-IO` with `Root Directory: site`.
  2. Configuring Vercel **Ignored Build Step** (`git diff HEAD^ HEAD --quiet -- site/`) so `site/` edits never trigger root Flutter Web builds and vice versa.
  3. Adding the custom subdomain in Vercel Domains and creating the Cloudflare DNS record (`Type: CNAME`, `Name: <subdomain>`, `Target: cname.vercel-dns.com`, Proxy DNS-only during ACME SSL issuance then Full (Strict)).
  4. Verifying live TLS, CSP headers, and APK download links via `curl -I`.
- [ ] **Step 3: Validate YAML syntax and commit**
  Run: `git status --short` (confirm root `vercel.json` and `.github/workflows/ci.yml` are untouched).
  ```bash
  git add .github/workflows/site_ci.yml site/docs/DEPLOYMENT_DNS.md
  git commit -m "ci(site): add path-filtered site CI workflow and Vercel + Cloudflare DNS runbook"
  ```

---

### Task 10: Core Web Vitals Optimization, Security Audit, Accessibility & Verification Gate

**Files:**
- Modify: `site/rsbuild.config.ts`, `site/index.html`, `site/src/**` (as needed for perf/a11y/security findings)
- Test: `site/tests/e2e/perfAndA11y.spec.ts`

**Interfaces:**
- Consumes: Complete `site/` build (`site/dist`)
- Produces: Audited, optimized production build with verified Core Web Vitals, zero high/critical audit issues, reduced-motion & keyboard accessibility compliance.

- [ ] **Step 1: Write failing performance, reduced-motion, and security-link E2E checks**
  Create `site/tests/e2e/perfAndA11y.spec.ts` asserting:
  - **Review Focus #4:** With `reducedMotion: 'reduce'`, all sections render with `opacity === '1'` and `VaultOMark` has no active infinite CSS animation.
  - Every external link (`target="_blank"`) includes `rel="noopener noreferrer"`.
  - Zero console errors or uncaught page errors across full scroll and theme switches.
  - Production bundle JS gzip size stays under performance budget (< 120 KB total initial JS).
- [ ] **Step 2: Run Web Performance & Code Optimization pass**
  Invoke `web-performance-optimization` and `application-performance-performance-optimization` (`code-optimization`): verify GPU-composited transforms only (`transform`/`opacity`), font `display=swap` + preconnect, zero layout shift (CLS), and clean GSAP ScrollTrigger teardown.
- [ ] **Step 3: Run Security Audit pass**
  Invoke `security-auditor`: verify `site/vercel.json` CSP, absence of `{@html}` XSS sinks, GitHub origin pinning, and `cd site && npm audit --audit-level=high`. If any unexpected failure occurs, invoke `systematic-debugging` (`superpowers:systematic-debugging`) before applying fixes.
- [ ] **Step 4: Run Code Review & Full Fresh Verification Gate**
  Invoke `superpowers:requesting-code-review` (and `superpowers:receiving-code-review` for any review findings), then invoke `superpowers:verification-before-completion` and run the full suite fresh:
  Run: `cd site && npm run test:unit && npm run build && npx playwright test && npm audit --audit-level=high`
  Expected: 100% PASS with zero errors, zero Vite packages, and root `vercel.json` / `ci.yml` unmodified (`git diff --name-only` shows only `site/**` and `.github/workflows/site_ci.yml`).
- [ ] **Step 5: Commit & Finish Branch**
  ```bash
  git add site/
  git commit -m "perf(site): optimize Core Web Vitals, verify security headers and accessibility"
  ```
  Invoke `superpowers:finishing-a-development-branch` to present merge/PR options and walk the user through their live Cloudflare subdomain DNS record.
