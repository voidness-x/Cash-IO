# Cash-IO Interactive Landing Page & APK Distribution Site — Design Document

**Date:** 2026-11-28  
**Project:** Cash-IO (`d:\CashIO`)  
**Target Directory:** `site/` (inside the existing `Cash-IO` monorepo)  
**Deployment:** Separate Vercel static project (`Root Directory: site`) behind a Cloudflare-managed subdomain

---

## 1. Intent & Why

Cash-IO is an air-gapped, zero-knowledge, double-entry personal finance ledger built with Flutter and a Rust cryptographic core (`cashio_core`). Today, users can only discover and download the Android APK by navigating raw GitHub Releases.

This project builds a dedicated, single-page **introduction and live demonstration site** where visitors can:
1. Understand Cash-IO's zero-knowledge, double-entry value proposition in seconds.
2. Experience the app visually through an **interactive, scroll-pinned animated phone mockup** with a quick guided cursor that tours Cash-IO's real 5-tab navigation (`Wallets`, `Budgets`, `Home`, `Insights`, `Settings`)—and immediately hands control to the visitor on click/tap.
3. Explore the engineering stack behind Cash-IO (**Flutter/Dart, Rust, SQLite, Shorebird, GitHub Actions**) via smooth, purposeful animations.
4. Download the **latest signed Android APK** directly from GitHub Releases (`voidness-x/Cash-IO`) with live version metadata, file size, and SHA-256 checksum visibility.
5. Preview Cash-IO's real **Lavender Obsidian** default theme (and switch between Cash-IO's built-in theme presets and Light/Dark modes), synced live across both the website and the phone mockup.

---

## 2. Goals, Non-Goals, and Anti-Goals

### Goals
- **Authentic Cash-IO Visual Identity:** Default to Cash-IO's exact `Lavender Obsidian` theme from `lib/core/theme/theme_controller.dart` (`#0B0F17` canvas, `#161D2B` surface, `#222C40` elevated surface, `#9D8DF1` accent, `#C4B5FD` light accent, `#7C6AE6` dark accent), **Space Grotesk** headings/wordmark + **Mukta** body typography, 10–22px luxury radii, frosted glass surfaces, and the `CASH-IO` wordmark with spinning `VaultOMark`.
- **Interactive Theme Switcher:** Allow visitors to switch between Cash-IO's 8 built-in presets (`Lavender Obsidian`, `Cyber Teal (Original)`, `Emerald Vault`, `Ocean Sapphire`, `Solar Amber`, `Royal Amethyst`, `Rose Quartz`, `Titanium Frost`) plus Light/Dark mode, always defaulting to `Lavender Obsidian` dark.
- **Scroll-Pinned Interactive Phone Demo:** Pin the phone mockup on desktop while scrolling through 5 feature chapters; animate a quick cursor across the 5-tab frosted floating pill dock with Cash-IO's exact pop-up scale transition (`0.955 -> 1.0`, fade, zero horizontal slide). Clicking/tapping inside the phone pauses the cursor and enables full manual exploration with a "Resume demo" pill.
- **Always-Current GitHub Releases APK Download:** Dynamically fetch the latest release from `https://api.github.com/repos/voidness-x/Cash-IO/releases/latest` (100% static, no backend proxy; graceful fallback to `https://github.com/voidness-x/Cash-IO/releases/latest`), exposing a **Universal (`cashio-<tag>-android.apk`, Recommended) / ARM64 (`cashio-<tag>-android-arm64.apk`, Slim 64-bit)** variant toggle with live version tag, file size, release date, and per-variant SHA-256 checksum read from GitHub API's native `asset.digest` (`sha256:...`) field plus a direct download link to `SHA256SUMS.txt` as fallback and a subtle "All releases & platforms" link.
- **Zero Vite Anywhere:** Use **Rsbuild (Rust-based Rspack) + Svelte 5 + TypeScript + Tailwind CSS v4**, with zero Vite dependencies in build or test tooling.
- **Test-Driven Development (TDD):** Every logic module, state machine, API parser, and UI/interaction contract is developed test-first.
- **Full Installed Skill Utilization:** Structure implementation phases to invoke all 10 workspace skills in `.agents/skills/` plus the `superpowers` workflow skills where each genuinely applies.
- **Cloudflare Subdomain + Separate Vercel Host:** Deploy `site/` as an independent Vercel project without disturbing the root `vercel.json` (which deploys Flutter Web), and document exact Cloudflare DNS records (`CNAME` + SSL/TLS settings).

### Non-Goals
- Multi-page routing (`/changelog`, `/docs`, `/privacy`) in v1—this is a single scrollable showcase page.
- Embedding the compiled Flutter Web WASM runtime inside the landing page.
- Backend servers, databases, analytics trackers, or third-party telemetry (staying true to Cash-IO's zero-knowledge ethos).
- Hosting APK binaries directly inside the Git repo or Vercel static bundle.

### Anti-Goals (Failure Modes Even If Technically Working)
- **Janky or fighting animations:** Scroll animations that drop frames, lock scrolling, or fight the user when they try to interact with the phone mockup.
- **Stale or broken download links:** Hardcoded APK URLs that break on the next release, or a download button that fails silently when GitHub API rate-limits.
- **Theme mismatch:** Using generic neon/SaaS colors or the outdated README teal as the default instead of `Lavender Obsidian`.
- **Breaking Flutter Web deployment:** Modifying root `vercel.json` or `web/` in a way that breaks `scripts/vercel_build.sh`.
- **Accessibility neglect:** Ignoring `prefers-reduced-motion`, keyboard navigation, or contrast ratios across presets and Light/Dark modes.

---

## 3. Constraints

- **No Vite:** Neither `vite`, `@sveltejs/kit` (which wraps Vite), nor `vitest` may be used. Build uses **Rsbuild (`@rsbuild/core` + `@rsbuild/plugin-svelte`)**; unit tests use **Node's native test runner (`node:test`) with `tsx`** (or `@rstest/core`); browser/UI/E2E/accessibility tests use **Playwright**.
- **Repository Co-location:** Lives in `d:\CashIO\site\` on the same repo as the Flutter/Rust app, isolated from Flutter's `pubspec.yaml` and root `vercel.json`.
- **Separate Vercel Project:** Configured via `site/vercel.json` with strict security headers (`Content-Security-Policy`, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`) and static build output `site/dist`.
- **Cloudflare DNS:** Subdomain (e.g. `cashio.<domain>` or `app.<domain>`) pointed via `CNAME` to Vercel's DNS target (`cname.vercel-dns.com`), with Cloudflare SSL/TLS set to Full (Strict) and proxy toggle guidance for Vercel SSL issuance.
- **Zero-Telemetry Privacy:** No third-party tracking scripts; only Google Fonts (or self-hosted `Space Grotesk` + `Mukta` subsets for performance/privacy) and the client-side read-only GitHub Releases API request.
- **Motion Respect:** All animations (cursor loop, `VaultOMark` rotation, GSAP ScrollTrigger reveals, tech-stack orbits/marquees) must respect `prefers-reduced-motion: reduce`.

---

## 4. Approaches Considered

### Build & Hosting Setup
1. **Rsbuild (Rspack) + Svelte 5 in `site/`, deployed to a separate Vercel project (Selected):**
   - *Pros:* Rust-based bundler (zero Vite, aligns with Cash-IO's Rust core), native Svelte 5 runes (`$state`, `$derived`, `$effect`), Tailwind CSS v4, fast builds, clean static output (`site/dist`), zero impact on root Flutter Web Vercel deployment.
   - *Cons:* Slightly smaller ecosystem of starter templates than SvelteKit; no built-in SSR/multi-page router (not needed for a single-page showcase).
2. **SvelteKit (`@sveltejs/adapter-static`) in `site/` (Rejected):**
   - *Pros:* Built-in multi-page routing and prerendering.
   - *Cons:* Uses Vite under the hood, violating the explicit "no Vite" requirement.
3. **Separate GitHub Repository (Rejected):**
   - *Pros:* Independent git history.
   - *Cons:* Splits repo management and drifts away from the app's theme tokens and release metadata.

### Interactive Phone Mockup Choreography
1. **Scroll-Pinned Showcase + Instant Interactive Takeover (Selected):**
   - *Pros:* Ties each scroll chapter (`Home`, `Wallets`, `Budgets`, `Insights`, `Settings`) directly to the phone screen via a quick guided cursor; clicking/tapping inside the phone pauses the cursor immediately so visitors can explore freely, with a "Resume demo" pill. Stacks cleanly into an auto-looping card on mobile viewports (`< 1024px`).
   - *Cons:* Requires careful ScrollTrigger cleanup and responsive breakpoint handling.
2. **Hero-Only Self-Looping Mockup (Rejected):**
   - *Pros:* Simpler layout.
   - *Cons:* Less engaging storytelling and disconnects feature copy from the visual demonstration.

---

## 5. Architecture & Page Design

### 5.1 Single-Page Section Flow
1. **Top Navigation Bar (Sticky Frosted Glass):**
   - `CASH-IO` wordmark (`Space Grotesk` w800, accent-tinted `O`) + subtle spinning `VaultOMark` emblem.
   - Section anchor links (`Demo`, `Stack`, `Security`, `Download`).
   - **Theme Switcher Popover:** Preset swatches for all 8 Cash-IO themes (defaulting to `Lavender Obsidian`) + Dark/Light mode toggle.
   - Compact "Download APK" CTA button.
2. **Hero Section:**
   - Headline & tagline (`Air-Gapped. Zero-Knowledge. Double-Entry.`).
   - Live release pill (e.g., `v3.3.0 • Android APK • Verified SHA-256`).
   - Primary CTA (`Download Latest APK`) + Secondary CTA (`Watch Interactive Demo` smooth-scrolls to the phone showcase).
   - Subtle ambient obsidian radial glow synced to active theme accent.
3. **Scroll-Pinned Interactive Phone Demonstration (`#demo`):**
   - **Desktop (`>= 1024px`):** Two-column layout—left column has 5 scrollable feature chapters; right column pins the high-fidelity Android phone bezel.
   - **Mobile (`< 1024px`):** Phone sits cleanly above chapter selector pills with an auto-looping cursor that pauses on tap.
   - **5 Real Cash-IO Screens Inside the Phone:**
     - `Home` (Dashboard): Total Net Worth card, Income/Expense pills, animated cashflow sparkline, recent balanced postings.
     - `Wallets` (Accounts): Multi-currency accounts (`USD`, `EUR`, `IQD`) with Asset/Liability badges and vault isolation pill.
     - `Budgets` (Envelopes & Goals): 50/30/20 Needs/Wants/Savings progress bars, locked goal vault switch, spare-change round-up simulator toggle.
     - `Insights` (Forecast & Intelligence): On-device runway adequacy tier, velocity spike alert, zero-telemetry badge.
     - `Settings` (Vaults & OTA): Multi-vault switcher (Personal / Business / Decoy), Theme Studio preview synced with page theme, signed OTA update status.
   - **Floating Frosted 5-Tab Pill Dock:** Mirrors `MainScaffold` (`Wallets`, `Budgets`, `Home` with raised `VaultOMark`, `Insights`, `Settings`) with fade + scale (`0.955 -> 1.0`) screen transitions.
   - **Quick Animated Cursor:** Spring-interpolated pointer (`svelte/motion` `Spring`) with tap-ripple feedback that glides to tabs and interactive elements inside the phone. Any pointer/keyboard interaction inside the phone switches state from `guided` to `interactive` and displays a "Resume tour" pill.
4. **Animated Engineering & Tech Stack Showcase (`#stack`):**
   - Interactive animated architecture cards & flowing data-pipeline visual showing the real tools behind Cash-IO:
     - **Flutter & Dart** (60fps cross-platform UI, Obsidian design system)
     - **Rust (`cashio_core`)** (Argon2id, AES-256-GCM, CRDT Lamport sync)
     - **SQLite** (Atomic double-entry ledger, integer minor-unit precision)
     - **Shorebird** (Self-healing OTA code push)
     - **GitHub Actions & Releases** (CI matrix, DevSecOps audit, signed APK delivery)
   - Built with smooth staggered scroll reveals and hover/focus micro-interactions.
5. **Security & Zero-Knowledge Architecture (`#security`):**
   - Visual breakdown of Cash-IO's guarantees: $\sum \text{postings} = 0$ double-entry invariant, 12-word BIP-39 recovery phrases, 5-strike brute-force lockout, encrypted `.cashio.bak` pre-update snapshots, and air-gapped operation.
6. **Live APK Download & Verification Hub (`#download`):**
   - Fetches `https://api.github.com/repos/voidness-x/Cash-IO/releases/latest` via a hardened, typed client with timeout, schema validation, sessionStorage caching (respecting GitHub's 60 req/hr unauthenticated limit), and static fallback.
   - Displays: version tag, release date, **Universal (Recommended) / ARM64 (Slim 64-bit)** variant toggle, per-variant APK file size, direct `.apk` download button, copyable **SHA-256 checksum** parsed from GitHub API's native `asset.digest` (`sha256:...`) with a `sha256sum` verification snippet + direct `SHA256SUMS.txt` fallback link, a subtle "All releases & platforms" link to GitHub Releases, and a step-by-step Android sideload install guide.
7. **Footer:**
   - MIT License, GitHub repository link, `SECURITY.md` link, and zero-telemetry statement.

### 5.2 Theme System (Synced with `lib/core/theme/theme_controller.dart`)
CSS custom properties driven by a reactive Svelte 5 `$state` theme store (`site/src/lib/theme/themeStore.svelte.ts`) persisted in `localStorage` (optional, defaulting to `indigo_obsidian` dark):
- Default preset `indigo_obsidian` (**Lavender Obsidian**):
  - `--bg-primary: #0B0F17`, `--bg-surface: #161D2B`, `--bg-elevated: #222C40`
  - `--accent: #9D8DF1`, `--accent-light: #C4B5FD`, `--accent-dark: #7C6AE6`
- All 7 additional presets copied verbatim from `theme_controller.dart`: `cyber_teal_original`, `emerald_vault`, `ocean_sapphire`, `solar_amber`, `royal_amethyst`, `rose_quartz`, `midnight_mono`.
- Light mode surfaces derived from `OriginalCashIOThemeSnapshot` (`#EAEAEA`, `#FFFFFF`, `#F3F4F6`, `#3C4048` text) with accessible contrast.

### 5.3 Vercel & Cloudflare Subdomain DNS Architecture
- `site/vercel.json`:
  - `buildCommand: "npm run build"`, `outputDirectory: "dist"`, `framework: null`.
  - Strict security headers (`CSP`, `HSTS`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, `Permissions-Policy`).
  - Immutable cache headers for hashed `/static/*` bundles.
- `site/docs/DEPLOYMENT_DNS.md`:
  - Step-by-step Vercel project creation (`Root Directory: site`) linked to `voidness-x/Cash-IO`.
  - Vercel **Ignored Build Step** configuration (`git diff HEAD^ HEAD --quiet -- site/` for the landing project, and inverse guidance for the Flutter Web project) so `site/`-only commits do not trigger Flutter Web rebuilds—without modifying root `vercel.json` or `.github/workflows/ci.yml`.
  - Exact Cloudflare DNS record (`Type: CNAME`, `Name: <subdomain>`, `Target: cname.vercel-dns.com`, Proxy status guidance for Vercel ACME TLS issuance, and SSL/TLS `Full (Strict)` verification).
- `.github/workflows/site_ci.yml` *(builder call)*:
  - Dedicated path-filtered GitHub Actions workflow (`paths: ['site/**']`) running unit tests, Rsbuild production build, Playwright E2E suite, zero-Vite lockfile guard, and `npm audit` on pushes/PRs touching `site/`.

---

## 6. Skill & TDD Execution Strategy (Phased)

The implementation plan will organize development into clear phases, strictly **test-driven** (`test-driven-development`), and explicitly invoke all 10 workspace skills plus the `superpowers` package where each fits naturally:

| Phase | Focus | Skills Invoked |
|---|---|---|
| **Phase 0: Isolation & Architecture** | Worktree setup, C4 architecture diagram of `site/` + GitHub Releases + Vercel/Cloudflare boundary | `superpowers:using-git-worktrees`, `c4-architecture`, `superpowers:writing-plans` |
| **Phase 1: Foundation, Tokens & Design System (TDD)** | Rsbuild + Svelte 5 + Tailwind CSS v4 setup (zero Vite), design tokens, all 8 presets + Light/Dark theme store, typography & UI tokens | `tailwind-patterns`, `ui-ux-pro-max`, `test-driven-development` |
| **Phase 2: GitHub Releases Client & Security (TDD)** | Typed GitHub Releases API client, caching/rate-limit resilience, URL origin pinning (`github.com` / `objects.githubusercontent.com`), SHA-256 parser, CSP headers | `api-design-principles`, `api-security-best-practices`, `test-driven-development` |
| **Phase 3: Interactive Phone Mockup & Cursor Engine (TDD)** | Phone state machine (`guided` vs `interactive`), 5 real Cash-IO screens, 5-tab floating pill dock, `VaultOMark`, spring cursor & GSAP ScrollTrigger choreography | `ui-ux-pro-max`, `tailwind-patterns`, `test-driven-development` |
| **Phase 4: Full Page Sections & Tech Stack Animations (TDD)** | Hero, Theme Switcher popover, Animated Tech Stack, Security & Double-Entry visual, Download & Verification Hub, Footer | `ui-ux-pro-max`, `tailwind-patterns`, `test-driven-development` |
| **Phase 5: Performance, Security Audit & Verification** | Bundle/Core Web Vitals tuning (LCP, CLS, INP, font loading, GPU-composited transforms), DevSecOps security audit (CSP, XSS, dependency audit, link integrity), debugging any test/build issues, full Playwright E2E + accessibility verification, Vercel + Cloudflare DNS runbook | `web-performance-optimization`, `application-performance-performance-optimization` (`code-optimization`), `security-auditor`, `systematic-debugging`, `superpowers:requesting-code-review`, `superpowers:verification-before-completion`, `superpowers:finishing-a-development-branch` |

*(During execution, `superpowers:subagent-driven-development` or `superpowers:executing-plans` + `superpowers:dispatching-parallel-agents` orchestrate the tasks.)*

---

## 7. Left to the Builder

- Exact sample financial numbers and placeholder transaction labels inside the simulated phone mockup (must obey double-entry balance consistency and multi-currency realism, e.g. USD/EUR/IQD).
- Exact SVG vector paths for the tech-stack icons and decorative background mesh.
- Specific Rsbuild plugin/Tailwind v4 PostCSS config boilerplate and Playwright viewport matrix details (desktop 1440px, tablet 768px, mobile 390px).
- Exact copywriting polish for feature headlines and micro-copy, keeping Cash-IO's concise, technical, high-trust tone.
