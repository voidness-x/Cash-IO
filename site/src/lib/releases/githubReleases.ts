export const GITHUB_REPO = 'voidness-x/Cash-IO';
export const LATEST_RELEASE_API_URL =
  'https://api.github.com/repos/voidness-x/Cash-IO/releases/latest';
export const FALLBACK_RELEASE_URL =
  'https://github.com/voidness-x/Cash-IO/releases/latest';
export const RELEASE_CACHE_KEY = 'cashio_site_latest_release_v1';
export const RELEASE_CACHE_TTL_MS = 10 * 60 * 1000;

const DEFAULT_FETCH_TIMEOUT_MS = 6000;
const PINNED_DOWNLOAD_PREFIX = `https://github.com/${GITHUB_REPO}/releases/download/`;
const PINNED_RELEASE_PAGE_PREFIX = `https://github.com/${GITHUB_REPO}/releases/`;
const SHA256_DIGEST_RE = /^sha256:([a-f0-9]{64})$/i;
const HEX64_RE = /^[a-f0-9]{64}$/;
const CONTROL_OR_SPACE_RE = /[\u0000-\u0020\u007F]/;

export type ApkVariant = 'universal' | 'arm64';

export interface ApkArtifact {
  variant: ApkVariant;
  label: string;
  badge: string;
  filename: string;
  downloadUrl: string;
  sizeBytes: number;
  sha256: string | null;
}

export interface ReleaseInfo {
  tag: string;
  publishedAt: string | null;
  releaseUrl: string;
  checksumsUrl: string | null;
  artifacts: Partial<Record<ApkVariant, ApkArtifact>>;
  isFallback: boolean;
}

export interface FetchLatestReleaseOptions {
  fetchFn?: typeof fetch;
  storage?: Pick<Storage, 'getItem' | 'setItem'>;
  timeoutMs?: number;
  nowMs?: number;
}

interface CachedReleaseEnvelope {
  cachedAt: number;
  data: ReleaseInfo;
}

interface ApkVariantSpec {
  variant: ApkVariant;
  label: string;
  badge: string;
  matches: (name: string) => boolean;
}

const APK_VARIANT_SPECS: readonly ApkVariantSpec[] = [
  {
    variant: 'universal',
    label: 'Universal APK',
    badge: 'Recommended',
    matches: (name) =>
      name.endsWith('-android.apk') && !name.endsWith('-android-arm64.apk'),
  },
  {
    variant: 'arm64',
    label: 'ARM64 Slim APK',
    badge: '64-bit • Smaller',
    matches: (name) => name.endsWith('-android-arm64.apk'),
  },
];

function isPlainRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function createFallbackRelease(): ReleaseInfo {
  return {
    tag: 'Latest',
    publishedAt: null,
    releaseUrl: FALLBACK_RELEASE_URL,
    checksumsUrl: null,
    artifacts: {},
    isFallback: true,
  };
}

function hasSafeRelativePath(suffix: string, minSegments: number): boolean {
  if (suffix.length === 0) return false;
  const segments = suffix.split('/');
  if (segments.length < minSegments) return false;

  for (const segment of segments) {
    if (segment.length === 0 || segment === '.' || segment === '..') {
      return false;
    }
    let decoded: string;
    try {
      decoded = decodeURIComponent(segment);
    } catch {
      return false;
    }
    if (
      decoded === '.' ||
      decoded === '..' ||
      decoded.includes('..') ||
      decoded.includes('/') ||
      decoded.includes('\\')
    ) {
      return false;
    }
  }

  return true;
}

function isPinnedGitHubUrl(
  url: unknown,
  requiredPrefix: string,
  minSuffixSegments: number
): url is string {
  if (typeof url !== 'string' || url !== url.trim() || CONTROL_OR_SPACE_RE.test(url)) return false;
  if (!url.startsWith(requiredPrefix)) return false;
  if (url.includes('?') || url.includes('#') || url.includes('\\')) return false;

  let parsed: URL;
  try {
    parsed = new URL(url);
  } catch {
    return false;
  }

  if (
    parsed.protocol !== 'https:' ||
    parsed.hostname !== 'github.com' ||
    parsed.port !== '' ||
    parsed.username !== '' ||
    parsed.password !== '' ||
    parsed.search !== '' ||
    parsed.hash !== ''
  ) {
    return false;
  }

  const suffix = url.slice(requiredPrefix.length);
  return hasSafeRelativePath(suffix, minSuffixSegments);
}

/**
 * Formats a byte count cleanly into B, KB, or MB (e.g. `24.6 MB`).
 */
export function formatBytes(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) return '0 B';
  if (bytes < 1024) return `${Math.round(bytes)} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

/**
 * Strictly validates a GitHub asset digest of the form `sha256:<64 hex>`.
 * Returns lowercase 64-char hex, or `null` when missing/malformed.
 */
export function parseSha256Digest(digest: unknown): string | null {
  if (typeof digest !== 'string') return null;
  const match = SHA256_DIGEST_RE.exec(digest);
  return match ? match[1].toLowerCase() : null;
}

/**
 * Strictly validates that an asset URL points to a pinned HTTPS release download
 * under `https://github.com/voidness-x/Cash-IO/releases/download/...` without
 * traversal segments, queries, fragments, or userinfo tricks.
 */
export function isPinnedDownloadUrl(url: unknown): url is string {
  return isPinnedGitHubUrl(url, PINNED_DOWNLOAD_PREFIX, 2);
}

/**
 * Parses and sanitizes a GitHub Releases REST API v3 payload into `ReleaseInfo`.
 * Drops any asset whose download URL fails `isPinnedDownloadUrl`, and falls
 * back to `FALLBACK_RELEASE_URL` when the payload or APK artifacts are invalid.
 */
export function parseGitHubRelease(raw: unknown): ReleaseInfo {
  if (!isPlainRecord(raw) || !Array.isArray(raw.assets)) {
    return createFallbackRelease();
  }

  const tag =
    typeof raw.tag_name === 'string' && raw.tag_name.trim().length > 0
      ? raw.tag_name.trim()
      : 'Latest';
  const publishedAt =
    typeof raw.published_at === 'string' && raw.published_at.trim().length > 0
      ? raw.published_at.trim()
      : null;
  const releaseUrl = isPinnedGitHubUrl(
    raw.html_url,
    PINNED_RELEASE_PAGE_PREFIX,
    1
  )
    ? raw.html_url
    : FALLBACK_RELEASE_URL;

  let checksumsUrl: string | null = null;
  const artifacts: Partial<Record<ApkVariant, ApkArtifact>> = {};

  for (const item of raw.assets) {
    if (!isPlainRecord(item)) continue;
    const name = item.name;
    if (typeof name !== 'string' || !isPinnedDownloadUrl(item.browser_download_url)) {
      continue;
    }

    if (name === 'SHA256SUMS.txt') {
      checksumsUrl = item.browser_download_url;
      continue;
    }

    const spec = APK_VARIANT_SPECS.find((entry) => entry.matches(name));
    if (!spec) continue;

    const sizeBytes =
      typeof item.size === 'number' && Number.isFinite(item.size) && item.size >= 0
        ? item.size
        : 0;

    artifacts[spec.variant] = {
      variant: spec.variant,
      label: spec.label,
      badge: spec.badge,
      filename: name,
      downloadUrl: item.browser_download_url,
      sizeBytes,
      sha256: parseSha256Digest(item.digest),
    };
  }

  if (!artifacts.universal && !artifacts.arm64) {
    return createFallbackRelease();
  }

  return {
    tag,
    publishedAt,
    releaseUrl,
    checksumsUrl,
    artifacts,
    isFallback: false,
  };
}

function isValidArtifact(value: unknown, expectedVariant: ApkVariant): boolean {
  if (!isPlainRecord(value)) return false;
  return (
    value.variant === expectedVariant &&
    typeof value.label === 'string' &&
    typeof value.badge === 'string' &&
    typeof value.filename === 'string' &&
    isPinnedDownloadUrl(value.downloadUrl) &&
    typeof value.sizeBytes === 'number' &&
    Number.isFinite(value.sizeBytes) &&
    value.sizeBytes >= 0 &&
    (value.sha256 === null ||
      (typeof value.sha256 === 'string' && HEX64_RE.test(value.sha256)))
  );
}

function isValidCachedRelease(value: unknown): value is ReleaseInfo {
  if (!isPlainRecord(value) || value.isFallback !== false) return false;
  if (typeof value.tag !== 'string' || value.tag.length === 0) return false;
  if (value.publishedAt !== null && typeof value.publishedAt !== 'string') {
    return false;
  }
  if (
    value.releaseUrl !== FALLBACK_RELEASE_URL &&
    !isPinnedGitHubUrl(value.releaseUrl, PINNED_RELEASE_PAGE_PREFIX, 1)
  ) {
    return false;
  }
  if (value.checksumsUrl !== null && !isPinnedDownloadUrl(value.checksumsUrl)) {
    return false;
  }
  if (!isPlainRecord(value.artifacts)) return false;

  const hasUniversal = value.artifacts.universal !== undefined;
  const hasArm64 = value.artifacts.arm64 !== undefined;
  if (!hasUniversal && !hasArm64) return false;

  if (hasUniversal && !isValidArtifact(value.artifacts.universal, 'universal')) {
    return false;
  }
  if (hasArm64 && !isValidArtifact(value.artifacts.arm64, 'arm64')) {
    return false;
  }
  return true;
}

function resolveStorage(
  explicit?: Pick<Storage, 'getItem' | 'setItem'>
): Pick<Storage, 'getItem' | 'setItem'> | undefined {
  if (explicit) return explicit;
  try {
    if (typeof globalThis !== 'undefined' && 'sessionStorage' in globalThis) {
      return globalThis.sessionStorage;
    }
  } catch {
    return undefined;
  }
  return undefined;
}

function readFreshCache(
  storage: Pick<Storage, 'getItem' | 'setItem'> | undefined,
  nowMs: number
): ReleaseInfo | null {
  if (!storage) return null;
  try {
    const raw = storage.getItem(RELEASE_CACHE_KEY);
    if (!raw) return null;
    const parsed: unknown = JSON.parse(raw);
    if (!isPlainRecord(parsed)) return null;

    const cachedAt = parsed.cachedAt;
    if (typeof cachedAt !== 'number' || !Number.isFinite(cachedAt)) return null;
    const ageMs = nowMs - cachedAt;
    if (ageMs < 0 || ageMs >= RELEASE_CACHE_TTL_MS) return null;

    if (!isValidCachedRelease(parsed.data)) return null;
    return parsed.data;
  } catch {
    return null;
  }
}

function writeCache(
  storage: Pick<Storage, 'getItem' | 'setItem'> | undefined,
  nowMs: number,
  data: ReleaseInfo
): void {
  if (!storage || data.isFallback) return;
  try {
    const envelope: CachedReleaseEnvelope = { cachedAt: nowMs, data };
    storage.setItem(RELEASE_CACHE_KEY, JSON.stringify(envelope));
  } catch {
    // Ignore quota or storage security errors.
  }
}

/**
 * Fetches and validates the latest Cash-IO GitHub release with a 10-minute
 * sessionStorage cache, abort timeout protection, and guaranteed fallback.
 */
export async function fetchLatestRelease(
  options: FetchLatestReleaseOptions = {}
): Promise<ReleaseInfo> {
  const nowMs = options.nowMs ?? Date.now();
  const storage = resolveStorage(options.storage);
  const cached = readFreshCache(storage, nowMs);
  if (cached) return cached;

  const fetchFn =
    options.fetchFn ??
    (typeof globalThis.fetch === 'function'
      ? globalThis.fetch.bind(globalThis)
      : undefined);
  if (!fetchFn) {
    return createFallbackRelease();
  }

  const timeoutMs =
    typeof options.timeoutMs === 'number' &&
    Number.isFinite(options.timeoutMs) &&
    options.timeoutMs > 0
      ? options.timeoutMs
      : DEFAULT_FETCH_TIMEOUT_MS;

  const controller = new AbortController();
  let timer: ReturnType<typeof setTimeout> | undefined;

  try {
    const response = await new Promise<Response>((resolve, reject) => {
      timer = setTimeout(() => {
        controller.abort();
        reject(new DOMException('Request timed out', 'AbortError'));
      }, timeoutMs);

      fetchFn(LATEST_RELEASE_API_URL, {
        headers: {
          Accept: 'application/vnd.github+json',
        },
        signal: controller.signal,
      }).then(resolve, reject);
    });

    if (!response.ok) {
      return createFallbackRelease();
    }

    const payload: unknown = await response.json();
    const release = parseGitHubRelease(payload);
    writeCache(storage, nowMs, release);
    return release;
  } catch {
    return createFallbackRelease();
  } finally {
    if (timer !== undefined) {
      clearTimeout(timer);
    }
  }
}
