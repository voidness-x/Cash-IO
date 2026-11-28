# Cash-IO Landing Site — Deployment & Cloudflare Subdomain DNS Runbook

This runbook documents how to deploy the standalone Cash-IO landing site (`site/`) as an **isolated Vercel project** backed by the `voidness-x/Cash-IO` monorepo, isolate monorepo builds so Flutter Web and the landing site never trigger unnecessary rebuilds, bind a Cloudflare-managed subdomain, and verify TLS, security headers, and live release artifacts after deploy.

> **Important:** The Flutter Web app uses the repository root `vercel.json` (`buildCommand: "bash scripts/vercel_build.sh"`, `outputDirectory: "build/web"`). The landing site uses `site/vercel.json` (`buildCommand: "npm run build"`, `outputDirectory: "dist"`, `framework: null`). **Do not modify root `vercel.json`**.

---

## 1. Separate Vercel Project Setup (`voidness-x/Cash-IO`)

Create a dedicated Vercel project pointing to the `site/` subdirectory of the same GitHub repository:

1. Open the [Vercel Dashboard](https://vercel.com/dashboard) and click **Add New... → Project**.
2. Import **`voidness-x/Cash-IO`** from GitHub.
3. Under **Configure Project**:
   - **Project Name:** e.g. `cashio-site` (or `cashio-landing`)
   - **Root Directory:** click **Edit** and set it to `site`
   - **Framework Preset:** `Other` (Vercel automatically reads `site/vercel.json`)
   - Verify **Build and Output Settings** match `site/vercel.json` (leave overrides toggled off unless needed):
     - **Build Command:** `npm run build` (runs `rsbuild build`)
     - **Output Directory:** `dist`
     - **Install Command:** `npm ci` (default)
4. Click **Deploy**.
5. Confirm under **Project Settings → General → Node.js Version** that Node **`22.x`** is selected (matching `.github/workflows/site_ci.yml`).

### What `site/vercel.json` Configures Automatically

Every deployment from `site/` applies these edge response headers:

| Path | Header | Value |
| --- | --- | --- |
| `/(.*)` | `Content-Security-Policy` | `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; img-src 'self' data:; connect-src 'self' https://api.github.com; frame-ancestors 'none'; base-uri 'self'; form-action 'self'; upgrade-insecure-requests` |
| `/(.*)` | `Strict-Transport-Security` | `max-age=63072000; includeSubDomains; preload` |
| `/(.*)` | `X-Content-Type-Options` | `nosniff` |
| `/(.*)` | `X-Frame-Options` | `DENY` |
| `/(.*)` | `Referrer-Policy` | `no-referrer` |
| `/(.*)` | `Permissions-Policy` | `geolocation=(), microphone=(), camera=(), payment=()` |
| `/static/(.*)` | `Cache-Control` | `public, max-age=31536000, immutable` |

---

## 2. Monorepo Build Isolation (Vercel Ignored Build Step)

Because both Vercel projects watch `voidness-x/Cash-IO`, configure **Ignored Build Step** on **both** projects so `site/`-only commits never trigger slow Flutter Web rebuilds and Flutter/Rust commits never rebuild the landing page.

### Vercel Exit Code Convention

In **Project Settings → Git → Ignored Build Step**, Vercel executes your command before building:

- **Exit `0`** → **Skip** the build (no relevant files changed).
- **Exit `1`** (non-zero) → **Run** the build (relevant files changed).

`git diff HEAD^ HEAD --quiet -- <paths>` exits `0` when `<paths>` are unchanged between `HEAD^` and `HEAD`, and exits `1` when any file under `<paths>` changed.

### A. Landing Page Vercel Project (`Root Directory: site`)

Go to **Landing Project → Settings → Git → Ignored Build Step → Custom** and paste:

```bash
git diff HEAD^ HEAD --quiet -- .
```

- When **Root Directory** is `site`, `.` scopes the diff to `site/`.
- If you prefer an explicit repo-relative path check that is independent of working directory, use:

```bash
git diff HEAD^ HEAD --quiet -- ':(top)site/'
```

### B. Existing Flutter Web Vercel Project (Root `vercel.json`)

Do **not** edit root `vercel.json`. Instead, configure this purely in the Vercel UI:

Go to **Flutter Web Project → Settings → Git → Ignored Build Step → Custom** and paste:

```bash
git diff HEAD^ HEAD --quiet -- lib/ web/ assets/ pubspec.yaml vercel.json scripts/vercel_build.sh
```

- Commits touching only `site/**` or `.github/workflows/site_ci.yml` will return exit `0` on the Flutter Web project and skip the build cleanly.
- Commits touching `lib/`, `web/`, `assets/`, `pubspec.yaml`, `vercel.json`, or `scripts/vercel_build.sh` return exit `1` and trigger the Flutter Web build.

---

## 3. Cloudflare Subdomain DNS Setup

Replace `<subdomain>` and `<yourdomain.com>` with your real values (for example `cashio.yourdomain.com`).

### Step 1: Add the Domain in Vercel

1. Open the **Landing Page Vercel project** → **Settings → Domains**.
2. Enter `<subdomain>.<yourdomain.com>` (e.g. `cashio.yourdomain.com`) and click **Add**.
3. Copy the CNAME target Vercel displays in the Domains panel. This is usually `cname.vercel-dns.com` or a project-specific target such as `*.vercel-dns-017.com` (always prefer the exact target shown in Vercel).

### Step 2: Create the CNAME Record in Cloudflare

1. Open the [Cloudflare Dashboard](https://dash.cloudflare.com/) → select `<yourdomain.com>` → **DNS → Records**.
2. Click **Add record** with:
   - **Type:** `CNAME`
   - **Name:** `<subdomain>` (e.g. `cashio`)
   - **Target:** `cname.vercel-dns.com` *(or the exact `*.vercel-dns-017.com` target Vercel showed in Step 1)*
   - **TTL:** `Auto`
   - **Proxy status:** Start as **DNS only** (grey cloud)
3. Click **Save**.

### Step 3: TLS Issuance & Proxy Mode Guidance

- **Start with DNS only (grey cloud):** Vercel issues a Let's Encrypt TLS certificate via HTTP-01 ACME (`/.well-known/acme-challenge/*`). Keeping Cloudflare set to **DNS only** during initial setup avoids Cloudflare Universal SSL / redirect-loop interference so Vercel issues the certificate in ~30–120 seconds.
- **Recommended steady state — Keep DNS only:** Vercel already serves the static bundle via its global Anycast edge CDN with DDoS protection, Brotli/gzip compression, HTTP/2 & HTTP/3, and HSTS (`max-age=63072000; includeSubDomains; preload`). Keeping **DNS only** also guarantees every header in `site/vercel.json` reaches browsers unaltered.
- **Optional — Enabling Cloudflare Proxy (orange cloud) after TLS is valid:**
  1. Wait until Vercel's **Domains** tab shows **Valid Configuration** with a green checkmark.
  2. In Cloudflare → **SSL/TLS → Overview**, set encryption mode strictly to **Full (strict)** (never `Flexible` or `Full`, which causes infinite HTTPS redirect loops or unverified origin connections).
  3. Under **SSL/TLS → Edge Certificates**, ensure **Always Use HTTPS** does not conflict with Vercel's ACME HTTP-01 renewals if you later re-verify, and confirm **Universal SSL** does not strip or rewrite your `Content-Security-Policy` / `Strict-Transport-Security` headers.

---

## 4. Live Post-Deploy Verification Commands

Run these commands after DNS propagation and Vercel domain validation complete.

### 4.1 Verify DNS CNAME Resolution

Linux / macOS (`dig`):

```bash
dig +short CNAME <subdomain>.<yourdomain.com>
```

Expected output: `cname.vercel-dns.com.` (or your project-specific `*.vercel-dns-017.com.` target) when **DNS only** is active.

Windows / cross-platform (`nslookup`):

```powershell
nslookup -type=CNAME <subdomain>.<yourdomain.com>
```

### 4.2 Verify HTTP Status & Security Headers

Inspect root document headers:

```bash
curl -sI https://<subdomain>.<yourdomain.com>
```

Verify that the response includes HTTP `200` and all required security headers from `site/vercel.json`:

```bash
curl -sI https://<subdomain>.<yourdomain.com> | grep -iE '^(HTTP/|content-security-policy:|strict-transport-security:|x-frame-options:|x-content-type-options:|referrer-policy:|permissions-policy:)'
```

Expected header values:
- Status: `HTTP/2 200` (or `HTTP/1.1 200 OK`)
- `content-security-policy: default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; img-src 'self' data:; connect-src 'self' https://api.github.com; frame-ancestors 'none'; base-uri 'self'; form-action 'self'; upgrade-insecure-requests`
- `strict-transport-security: max-age=63072000; includeSubDomains; preload`
- `x-frame-options: DENY`
- `x-content-type-options: nosniff`
- `referrer-policy: no-referrer`
- `permissions-policy: geolocation=(), microphone=(), camera=(), payment=()`

You can also verify immutable caching on a built `/static/` asset (substitute an actual hashed filename from `curl -s https://<subdomain>.<yourdomain.com>`):

```bash
ASSET_PATH=$(curl -s https://<subdomain>.<yourdomain.com> | grep -oE '/static/[^"]+' | head -n 1)
curl -sI "https://<subdomain>.<yourdomain.com>${ASSET_PATH}" | grep -iE '^(HTTP/|cache-control:)'
```

Expected: `cache-control: public, max-age=31536000, immutable`.

### 4.3 Verify Live GitHub Release APK Links & SHA-256 Checksums

The landing page fetches the latest release metadata from `https://api.github.com/repos/voidness-x/Cash-IO/releases/latest` (defined in `site/src/lib/releases/githubReleases.ts`) and links directly to the signed Android APKs and `SHA256SUMS.txt` published by `.github/workflows/release_ota.yml`.

Check the latest release tag and asset URLs:

```bash
TAG=$(curl -fsSL https://api.github.com/repos/voidness-x/Cash-IO/releases/latest | grep -m1 '"tag_name"' | cut -d'"' -f4)
echo "Latest release tag: ${TAG}"
curl -sIL "https://github.com/voidness-x/Cash-IO/releases/download/${TAG}/cashio-${TAG}-android.apk" | grep -i '^HTTP/'
curl -sIL "https://github.com/voidness-x/Cash-IO/releases/download/${TAG}/cashio-${TAG}-android-arm64.apk" | grep -i '^HTTP/'
curl -sIL "https://github.com/voidness-x/Cash-IO/releases/download/${TAG}/SHA256SUMS.txt" | grep -i '^HTTP/'
```

Download the APKs and `SHA256SUMS.txt` into a clean temporary directory and verify cryptographic integrity:

```bash
mkdir -p /tmp/cashio-verify && cd /tmp/cashio-verify
TAG=$(curl -fsSL https://api.github.com/repos/voidness-x/Cash-IO/releases/latest | grep -m1 '"tag_name"' | cut -d'"' -f4)

curl -fSLO "https://github.com/voidness-x/Cash-IO/releases/download/${TAG}/cashio-${TAG}-android.apk"
curl -fSLO "https://github.com/voidness-x/Cash-IO/releases/download/${TAG}/cashio-${TAG}-android-arm64.apk"
curl -fSLO "https://github.com/voidness-x/Cash-IO/releases/download/${TAG}/SHA256SUMS.txt"

sha256sum --ignore-missing -c SHA256SUMS.txt
```

Expected output:

```text
cashio-<tag>-android.apk: OK
cashio-<tag>-android-arm64.apk: OK
```

*(Note: `SHA256SUMS.txt` also lists `cashio-<tag>-web.zip`, `manifest.json`, and optionally `cashio-<tag>-ios-unsigned.ipa`; `--ignore-missing` verifies only the downloaded APK files, or download all listed files and run `sha256sum -c SHA256SUMS.txt`.)*
