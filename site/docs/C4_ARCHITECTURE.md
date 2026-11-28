# C4 Architecture Specification — Cash-IO Landing Page (`site/`)

**Document Status:** Phase 0 Architecture Baseline (Pre-Implementation)  
**Repository:** `voidness-x/Cash-IO`  
**Baseline Commit (`HEAD`):** `15e54b3`  
**Branch:** `feat/cashio-landing-site`  
**Audience:** Cash-IO maintainers, frontend/DevSecOps engineers, and release/infrastructure reviewers  
**Authoritative Spec:** [`docs/superpowers/specs/2026-11-28-cashio-landing-page-design.md`](../../docs/superpowers/specs/2026-11-28-cashio-landing-page-design.md)

---

## 1. System Boundary & Explicit Non-Goals

The **Cash-IO Landing Page & APK Distribution Site** (`site/`) is a 100% static single-page web application (SPA) co-located in the Cash-IO Flutter/Rust monorepo. It introduces Cash-IO's air-gapped, zero-knowledge, double-entry architecture, provides a scroll-pinned interactive 5-tab phone demonstration, synchronizes Cash-IO's 8 theme presets (defaulting to `Lavender Obsidian` dark), and distributes signed Android APK releases directly from GitHub Releases.

### Explicit Boundary & Zero-Backend Guarantee

- **Zero backend servers:** No custom API servers, serverless functions, or databases exist for `site/`.
- **Zero telemetry:** No analytics trackers, session-replay scripts, or third-party tracking beacons are loaded. Only client-side read-only fetches to the GitHub Releases API (with static fallback) and typography assets (`Space Grotesk` + `Mukta`) are used.
- **Zero Vite anywhere:** Built with **Rsbuild (`@rsbuild/core` + `@rsbuild/plugin-svelte`, Rust-based Rspack) + Svelte 5 + TypeScript + Tailwind CSS v4 + GSAP**, tested with **`node:test` + `tsx`** and **Playwright**. Neither `vite`, `@sveltejs/kit`, nor `vitest` is permitted.
- **Monorepo & Deployment Isolation:** Root `vercel.json`, `web/`, `pubspec.yaml`, and `.github/workflows/ci.yml` remain **completely untouched**. The landing site deploys to a **separate Vercel static project** (`Root Directory: site`) behind a dedicated Cloudflare DNS subdomain.

---

## 2. Source & Planning Evidence Inventory

| Artifact | Status at `15e54b3` | Role in Architecture |
|---|---|---|
| `docs/superpowers/specs/2026-11-28-cashio-landing-page-design.md` | Existing (inspected) | Design specification defining goals, constraints, theme tokens, sections, and deployment boundaries |
| `vercel.json` | Existing (inspected) | Root Flutter Web Vercel config (`scripts/vercel_build.sh`, `build/web`) — **must remain untouched** |
| `pubspec.yaml` | Existing (inspected) | Root Flutter package definition (`cash_io` v3.3.0+30300, `voidness-x/Cash-IO`) — **must remain untouched** |
| `.github/workflows/ci.yml` | Existing (inspected) | Root Flutter & Rust CI workflow on `main` — **must remain untouched** |
| `.github/workflows/release_ota.yml` | Existing (inspected) | Publishes `cashio-<tag>-android.apk`, `cashio-<tag>-android-arm64.apk`, and `SHA256SUMS.txt` to GitHub Releases |
| `lib/core/theme/theme_controller.dart` | Existing (inspected) | Authoritative source for `indigo_obsidian` (`Lavender Obsidian`) and 7 additional theme presets |
| `site/` (Rsbuild + Svelte 5 + Tailwind v4 SPA) | Planned (Phases 1–5) | Target static application directory |
| `site/vercel.json` & `site/docs/DEPLOYMENT_DNS.md` | Planned (Phases 2 & 5) | Separate Vercel project config (`dist` output, strict CSP/security headers) & Cloudflare DNS runbook |
| `.github/workflows/site_ci.yml` | Planned (Phase 5) | Path-filtered (`site/**`) CI workflow for unit tests, Rsbuild build, Playwright E2E, zero-Vite guard, and `npm audit` |

---

## 3. C4 Level 1 — System Context

### 3.1 Personas

| Persona | Type | Goals & Interactions |
|---|---|---|
| **Visitor (Prospective User)** | Human User | Evaluates Cash-IO's zero-knowledge, double-entry capabilities; interacts with the scroll-pinned 5-tab phone demo; previews themes (`Lavender Obsidian` default + 7 presets, Light/Dark); downloads and SHA-256 verifies `cashio-<tag>-android.apk` or `cashio-<tag>-android-arm64.apk`. |
| **Cash-IO Maintainer** | Human User / Operator | Develops and tests `site/` locally and via `.github/workflows/site_ci.yml`; publishes signed mobile releases via `.github/workflows/release_ota.yml`; manages Cloudflare DNS (`CNAME`) and the separate Vercel static project. |

### 3.2 External Systems

| External System | Responsibility | Integration Protocol |
|---|---|---|
| **Cloudflare DNS** | Authoritative DNS routing for the landing subdomain (`CNAME` -> `cname.vercel-dns.com`) with `Full (Strict)` SSL/TLS | DNS / HTTPS Edge |
| **Vercel Static Hosting (Landing Project)** | Connected directly to `voidness-x/Cash-IO` via GitHub integration (`Root Directory: site` + Ignored Build Step); builds `site/dist` and serves immutable static assets with strict security headers | HTTPS (TLS 1.3) |
| **GitHub Releases API** | Serves latest release metadata (`GET https://api.github.com/repos/voidness-x/Cash-IO/releases/latest`), including `tag_name`, `published_at`, `assets[].size`, and `assets[].digest` (`sha256:...`) | HTTPS REST JSON (read-only, unauthenticated client-side fetch) |
| **GitHub Releases Binary Hosting** | Hosts signed release binaries (`cashio-<tag>-android.apk`, `cashio-<tag>-android-arm64.apk`) and `SHA256SUMS.txt` fallback checksums | HTTPS Direct Download (`github.com` / `objects.githubusercontent.com`) |
| **GitHub Actions CI/CD** | Runs path-filtered `.github/workflows/site_ci.yml` verification on `site/**` changes and `.github/workflows/release_ota.yml` on release tags (does not trigger Vercel deploys) | Git / GitHub Workflows |

### 3.3 System Context Diagram (Level 1)

```mermaid
flowchart TD
    visitor["Visitor - Prospective User\nExplores interactive demo,\nverifies checksums, downloads APK"]
    maintainer["Cash-IO Maintainer\nMaintains site/ code,\nships releases, manages DNS"]

    subgraph landingBoundary["Target Software System"]
        cashioSite["Cash-IO Landing Page SPA\nStatic showcase, 5-tab phone demo,\ntheme preview, APK verification hub"]
    end

    cfDns["Cloudflare DNS\nCNAME subdomain to cname.vercel-dns.com\nTLS Full Strict"]
    vercelSite["Separate Vercel Static Project\nGitHub integration (Root Directory: site)\nHosts site/dist with CSP and HSTS"]
    ghRepo["GitHub Repository\nvoidness-x/Cash-IO Monorepo"]
    ghApi["GitHub Releases API\nGET /repos/voidness-x/Cash-IO/releases/latest\nMetadata + asset.digest SHA-256"]
    ghBin["GitHub Releases Binary Hosting\ncashio-tag-android.apk, arm64.apk,\nSHA256SUMS.txt"]
    ghCi["Cash-IO Monorepo CI/CD\nsite_ci.yml (verify only) and release_ota.yml"]

    visitor -->|"1. Visits landing subdomain (HTTPS)"| cfDns
    cfDns -->|"2. Routes CNAME to Vercel edge"| vercelSite
    vercelSite -->|"3. Serves static SPA bundle"| cashioSite
    visitor -->|"4. Interacts with phone demo and theme switcher"| cashioSite
    cashioSite -->|"5. Client-side read-only fetch (HTTPS JSON)"| ghApi
    visitor -->|"6. Downloads signed APK or SHA256SUMS.txt"| ghBin
    maintainer -->|"7. Pushes site/** changes and release tags"| ghRepo
    ghRepo -->|"8. Triggers Vercel build via GitHub integration\n(Ignored Build Step checks site/)"| vercelSite
    ghRepo -->|"9. Triggers site_ci.yml or release_ota.yml"| ghCi
    ghCi -->|"10. Publishes signed APKs and SHA256SUMS.txt"| ghBin
```

---

## 4. C4 Level 2 — Container Architecture

### 4.1 Containers & Deployment Units

| Container | Technology & Runtime | Responsibility |
|---|---|---|
| **Cash-IO Landing Page SPA (`site/`)** | Rsbuild (Rspack) + Svelte 5 (Runes) + TypeScript + Tailwind CSS v4 + GSAP + `svelte/motion` (`Spring`) — zero Vite | Compiled to 100% static HTML/CSS/JS in `site/dist`. Executes entirely in the visitor's browser. |
| **SPA Theme Store (`themeStore.svelte.ts`)** | Svelte 5 `$state` runes + CSS custom properties + `localStorage` | Mirrors all 8 presets from `lib/core/theme/theme_controller.dart` (defaulting to `indigo_obsidian` dark) and Light/Dark mode across page and phone mockup. |
| **Phone Mockup & Cursor Engine** | Svelte 5 state machine (`guided` vs `interactive`) + `Spring` cursor + GSAP `ScrollTrigger` | Renders 5 Cash-IO tabs (`Wallets`, `Budgets`, `Home`, `Insights`, `Settings`) with floating frosted pill dock and `0.955 -> 1.0` scale transition; hands control to visitor on pointer/keyboard input. |
| **GitHub Releases Client** | Typed `fetch` client + `AbortController` timeout + origin pinning + `sessionStorage` cache | Queries `https://api.github.com/repos/voidness-x/Cash-IO/releases/latest`, parses `asset.digest` (`sha256:...`), validates download origins (`github.com` / `objects.githubusercontent.com`), and falls back to `SHA256SUMS.txt` / GitHub Releases URL on error or rate-limit. |
| **Browser Storage (`sessionStorage` / `localStorage`)** | Web Storage API (ephemeral / local only) | `sessionStorage` caches release metadata to stay within GitHub's 60 req/hr unauthenticated limit; `localStorage` optionally remembers the chosen theme preset. |
| **Separate Vercel Static Project** | Vercel Edge CDN configured via `site/vercel.json` (`Root Directory: site`) | Connected via GitHub repository integration (with Ignored Build Step `git diff HEAD^ HEAD --quiet -- site/`); runs `npm run build`, publishes `site/dist`, enforces strict CSP, HSTS, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, and immutable `/static/*` caching. |
| **Cloudflare DNS Edge** | Cloudflare `CNAME` (`<subdomain>` -> `cname.vercel-dns.com`), SSL/TLS `Full (Strict)` | Terminates/validates TLS and resolves the custom subdomain to Vercel without impacting the root Flutter Web project. |
| **Cash-IO Monorepo CI (`site_ci.yml`)** | GitHub Actions (`paths: ['site/**']`) + `node:test`/`tsx` + Playwright | Runs verification only (unit tests, Rsbuild production build check, Playwright E2E/a11y checks, zero-Vite lockfile verification, and `npm audit`); does not trigger Vercel deploys. |

### 4.2 Container Diagram (Level 2)

```mermaid
flowchart TD
    visitor["Visitor Browser\nDesktop >=1024px / Mobile <1024px"]
    maintainer["Cash-IO Maintainer\nGit + Browser"]

    cfEdge["Cloudflare DNS\nCNAME subdomain -> cname.vercel-dns.com\nSSL/TLS Full Strict"]
    vercelProj["Separate Vercel Static Project\nRoot Directory: site\nsite/vercel.json -> site/dist"]

    subgraph spaContainer["Container: Cash-IO Landing Page SPA (site/ - Static Browser Runtime)"]
        uiShell["Page Sections\nTopNav, Hero, Stack, Security, Download Hub, Footer"]
        themeStore["Theme Store (Svelte 5 $state)\n8 Presets + Light/Dark\nDefault: Lavender Obsidian"]
        phoneEngine["Phone Mockup & Cursor Engine\nGSAP ScrollTrigger + Spring Cursor\n5 Tabs + Takeover State Machine"]
        ghClient["GitHub Releases Client\nOrigin Pinning + Schema Check\nasset.digest SHA-256 Parser"]
        browserStore["Browser Storage\nsessionStorage (Release Cache)\nlocalStorage (Theme Pref)"]
    end

    ghApi["GitHub Releases API\nhttps://api.github.com/repos/voidness-x/Cash-IO/releases/latest"]
    ghReleaseFiles["GitHub Releases Binary Hosting\ncashio-tag-android.apk\ncashio-tag-android-arm64.apk\nSHA256SUMS.txt"]
    ghRepo["GitHub Repository\nvoidness-x/Cash-IO (site/**)"]
    siteCi["Cash-IO Monorepo CI\n.github/workflows/site_ci.yml\nVerification only (node:test, Rsbuild, Playwright, zero-Vite, audit)"]

    visitor -->|"HTTPS GET /"| cfEdge
    cfEdge -->|"HTTPS Proxy / CNAME"| vercelProj
    vercelProj -->|"Static HTML/JS/CSS + Security Headers"| uiShell

    uiShell <-->|"Theme tokens + mode"| themeStore
    themeStore <-->|"Read/write preference"| browserStore
    themeStore -->|"Syncs CSS vars to mockup"| phoneEngine
    uiShell -->|"Scroll chapters + chapter pills"| phoneEngine
    uiShell -->|"Requests latest APK metadata"| ghClient
    ghClient <-->|"Caches response (rate-limit guard)"| browserStore
    ghClient -->|"GET /releases/latest (HTTPS JSON)"| ghApi
    visitor -->|"Direct APK & SHA256SUMS.txt download"| ghReleaseFiles

    maintainer -->|"git push site/**"| ghRepo
    ghRepo -->|"Triggers path-filtered CI (site/**)"| siteCi
    ghRepo -->|"GitHub integration + Ignored Build Step\n(git diff HEAD^ HEAD --quiet -- site/)"| vercelProj
```

---

## 5. Key Data Flows

### 5.1 Live APK Fetch, Origin Pinning & SHA-256 Verification Flow

1. On mount (or Download Hub activation), the **GitHub Releases Client** checks `sessionStorage` for a fresh cached release payload to respect GitHub's 60 requests/hour unauthenticated rate limit.
2. On cache miss, it executes a read-only `GET https://api.github.com/repos/voidness-x/Cash-IO/releases/latest` with an `AbortController` timeout.
3. The parser validates the response schema, locates both Android release assets produced by `.github/workflows/release_ota.yml`:
   - **Universal (Recommended):** `cashio-<tag>-android.apk`
   - **Slim 64-bit (ARM64):** `cashio-<tag>-android-arm64.apk`
4. Download URLs are origin-pinned to `https://github.com/...` or `https://objects.githubusercontent.com/...`.
5. Per-variant SHA-256 checksums are extracted from GitHub API's native `asset.digest` (`sha256:...`), paired with a copyable `sha256sum` verification snippet and a direct link to the release's `SHA256SUMS.txt` asset as fallback.
6. If the API request fails or is rate-limited, the Download Hub degrades gracefully to `https://github.com/voidness-x/Cash-IO/releases/latest` and `SHA256SUMS.txt` without blocking the visitor.

```mermaid
sequenceDiagram
    actor Visitor
    participant Hub as Download Hub UI
    participant Client as GitHub Releases Client
    participant Cache as sessionStorage
    participant GHApi as GitHub Releases API
    participant GHBin as GitHub Releases Binaries

    Visitor->>Hub: Scrolls to #download or clicks Hero CTA
    Hub->>Client: getLatestRelease()
    Client->>Cache: Read cached release entry
    alt Fresh cache hit
        Cache-->>Client: Return validated ReleaseMetadata
        Client-->>Hub: Render Universal & ARM64 toggle + size + SHA-256
    else Cache miss or expired
        Client->>GHApi: GET /repos/voidness-x/Cash-IO/releases/latest
        alt 200 OK & valid schema
            GHApi-->>Client: tag_name, published_at, assets[] (digest, size, url)
            Client->>Client: Pin URL origin & parse sha256 digest
            Client->>Cache: Store normalized ReleaseMetadata
            Client-->>Hub: Render Universal & ARM64 toggle + size + SHA-256
        else Timeout / 403 rate limit / network error
            Client-->>Hub: Render static fallback links (/releases/latest & SHA256SUMS.txt)
        end
    end
    Visitor->>Hub: Selects Universal, ARM64, or fallback link
    Hub->>GHBin: Navigate to pinned .apk URL or /releases/latest
```

### 5.2 Theme Synchronization & Scroll-Pinned Interactive Phone Demo

1. **Theme Sync:** `themeStore.svelte.ts` initializes to `indigo_obsidian` (**Lavender Obsidian** dark: `#0B0F17` canvas, `#161D2B` surface, `#222C40` elevated, `#9D8DF1` accent). Selecting any of the 8 presets or toggling Dark/Light mode updates root CSS custom properties consumed simultaneously by the landing page sections and the embedded phone mockup.
2. **Guided Choreography vs. Instant Interactive Takeover:**
   - On desktop (`>= 1024px`), GSAP `ScrollTrigger` pins the Android phone bezel while scrolling through the 5 feature chapters (`Home`, `Wallets`, `Budgets`, `Insights`, `Settings`).
   - On mobile (`< 1024px`), the phone renders above chapter selector pills in auto-loop mode.
   - In `guided` mode, a `svelte/motion` `Spring` cursor glides across the 5-tab frosted floating pill dock and triggers Cash-IO's `0.955 -> 1.0` fade/scale screen transition.
   - Any pointer or keyboard interaction inside the phone immediately transitions the state machine from `guided` to `interactive`, halts the automated cursor, allows manual tab/widget exploration, and displays a `"Resume tour"` / `"Resume demo"` pill.
   - When `prefers-reduced-motion: reduce` is active, automated cursor glides, continuous `VaultOMark` rotation, and decorative scroll motion are disabled or reduced to instant state updates.

```mermaid
flowchart LR
    scrollOrTap["Scroll Chapter / Mobile Auto-Loop"] -->|"Mode = guided"| cursor["Spring Cursor Engine\nRespects prefers-reduced-motion"]
    themePick["Theme Switcher Popover\n8 Presets + Light/Dark"] -->|"Updates $state + CSS vars"| pageAndPhone["Page Chrome & Phone Screens\nSynced Live"]
    cursor -->|"Activates tab & dock"| phoneState["Phone Mockup State Machine\n5 Tabs + 0.955->1.0 Scale Transition"]
    userInput["Visitor Click / Tap / Key Inside Phone"] -->|"Mode = interactive\nPauses cursor"| phoneState
    resumePill["Resume Tour Pill"] -->|"Mode = guided"| cursor
```

---

## 6. Isolation Boundaries (Monorepo, Vercel & Cloudflare)

A core architectural invariant is complete operational isolation between the existing **Flutter Web + Rust application** at the repository root and the new **static landing page** in `site/`.

| Dimension | Existing Root App (Must Remain Untouched) | Landing Page (`site/`) |
|---|---|---|
| **Source Directories** | `lib/`, `rust/`, `web/`, `android/`, `ios/`, `test/`, `scripts/` | `site/src/`, `site/tests/`, `site/docs/` |
| **Package & Build Manifest** | `pubspec.yaml`, `pubspec.lock`, `rust/Cargo.toml` | `site/package.json`, `site/rsbuild.config.ts` |
| **CI Workflow** | `.github/workflows/ci.yml` (Flutter + Rust matrix on `main`) | `.github/workflows/site_ci.yml` (filtered to `paths: ['site/**']`) |
| **Vercel Config** | Root `vercel.json` (`scripts/vercel_build.sh` -> `build/web`) | `site/vercel.json` (`npm run build` -> `dist`, separate Vercel project with `Root Directory: site`) |
| **Vercel Ignored Build Step** | Skips Flutter Web rebuild when only `site/` changes (dashboard setting) | `git diff HEAD^ HEAD --quiet -- site/` (skips landing rebuild when `site/` is unchanged) |
| **DNS Routing** | Flutter Web deployment domain (unchanged) | Cloudflare `CNAME` subdomain -> `cname.vercel-dns.com` (`Full (Strict)` TLS) |

```mermaid
flowchart LR
    repo["voidness-x/Cash-IO Monorepo"]

    subgraph rootLane["Existing App Lane (Untouched)"]
        rootFiles["pubspec.yaml, web/, lib/, rust/\nRoot vercel.json (build/web)"]
        rootCi[".github/workflows/ci.yml\n.github/workflows/release_ota.yml"]
        vercelWeb["Vercel Project A: Flutter Web\nRoot Directory: ."]
    end

    subgraph siteLane["Landing Page Lane (Isolated)"]
        siteFiles["site/ (Rsbuild + Svelte 5 + Tailwind v4)\nsite/vercel.json (site/dist)"]
        siteCi[".github/workflows/site_ci.yml\nPath filter: site/**"]
        vercelLanding["Vercel Project B: Landing Page\nRoot Directory: site"]
        cfSub["Cloudflare DNS\nCNAME subdomain -> cname.vercel-dns.com\nTLS Full Strict"]
    end

    repo --> rootFiles
    repo --> siteFiles
    rootFiles --> rootCi
    rootFiles --> vercelWeb
    siteFiles --> siteCi
    siteFiles --> vercelLanding
    cfSub --> vercelLanding
```
