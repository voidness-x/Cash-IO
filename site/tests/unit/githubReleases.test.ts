import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  FALLBACK_RELEASE_URL,
  GITHUB_REPO,
  LATEST_RELEASE_API_URL,
  RELEASE_CACHE_KEY,
  RELEASE_CACHE_TTL_MS,
  fetchLatestRelease,
  formatBytes,
  isPinnedDownloadUrl,
  parseGitHubRelease,
  parseSha256Digest,
} from '../../src/lib/releases/githubReleases';

const VALID_HEX_UNIVERSAL = 'a'.repeat(64);
const VALID_HEX_ARM64 = '0123456789abcdef'.repeat(4);

function createMemoryStorage(initial: Record<string, string> = {}) {
  const map = new Map<string, string>(Object.entries(initial));
  return {
    getItem(key: string): string | null {
      return map.get(key) ?? null;
    },
    setItem(key: string, value: string): void {
      map.set(key, value);
    },
    dump(): Record<string, string> {
      return Object.fromEntries(map.entries());
    },
  };
}

function createValidReleasePayload(overrides: Record<string, unknown> = {}) {
  return {
    tag_name: 'v3.3.0',
    published_at: '2026-11-01T12:00:00Z',
    html_url: `https://github.com/${GITHUB_REPO}/releases/tag/v3.3.0`,
    assets: [
      {
        name: 'cashio-v3.3.0-android.apk',
        browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android.apk`,
        size: 25_794_970,
        digest: `sha256:${VALID_HEX_UNIVERSAL.toUpperCase()}`,
      },
      {
        name: 'cashio-v3.3.0-android-arm64.apk',
        browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android-arm64.apk`,
        size: 18_350_080,
        digest: `sha256:${VALID_HEX_ARM64}`,
      },
      {
        name: 'SHA256SUMS.txt',
        browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/SHA256SUMS.txt`,
        size: 420,
      },
    ],
    ...overrides,
  };
}

describe('GitHub Releases constants', () => {
  it('exposes expected repository, URLs, and 10-minute cache configuration', () => {
    assert.equal(GITHUB_REPO, 'voidness-x/Cash-IO');
    assert.equal(
      LATEST_RELEASE_API_URL,
      'https://api.github.com/repos/voidness-x/Cash-IO/releases/latest'
    );
    assert.equal(
      FALLBACK_RELEASE_URL,
      'https://github.com/voidness-x/Cash-IO/releases/latest'
    );
    assert.equal(RELEASE_CACHE_KEY, 'cashio_site_latest_release_v1');
    assert.equal(RELEASE_CACHE_TTL_MS, 10 * 60 * 1000);
  });
});

describe('formatBytes', () => {
  it('formats B, KB, and MB values cleanly', () => {
    assert.equal(formatBytes(0), '0 B');
    assert.equal(formatBytes(512), '512 B');
    assert.equal(formatBytes(1536), '1.5 KB');
    assert.equal(formatBytes(25_794_970), '24.6 MB');
    assert.equal(formatBytes(-10), '0 B');
    assert.equal(formatBytes(Number.NaN), '0 B');
  });
});

describe('parseSha256Digest', () => {
  it('normalizes valid sha256:<64 hex> digests to lowercase 64-char hex', () => {
    assert.equal(
      parseSha256Digest(`sha256:${VALID_HEX_UNIVERSAL.toUpperCase()}`),
      VALID_HEX_UNIVERSAL
    );
    assert.equal(
      parseSha256Digest(`SHA256:${VALID_HEX_ARM64}`),
      VALID_HEX_ARM64
    );
  });

  it('rejects malformed digests (md5, short hex, non-hex, whitespace, non-string)', () => {
    assert.equal(parseSha256Digest(`md5:${'a'.repeat(32)}`), null);
    assert.equal(parseSha256Digest(`sha256:${'a'.repeat(63)}`), null);
    assert.equal(parseSha256Digest(`sha256:${'a'.repeat(65)}`), null);
    assert.equal(parseSha256Digest(`sha256:${'z'.repeat(64)}`), null);
    assert.equal(parseSha256Digest(` sha256:${VALID_HEX_ARM64}`), null);
    assert.equal(parseSha256Digest(VALID_HEX_ARM64), null);
    assert.equal(parseSha256Digest(undefined), null);
    assert.equal(parseSha256Digest(null), null);
    assert.equal(parseSha256Digest(123), null);
  });
});

describe('isPinnedDownloadUrl', () => {
  it('accepts pinned HTTPS GitHub release download URLs for voidness-x/Cash-IO', () => {
    assert.equal(
      isPinnedDownloadUrl(
        `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android.apk`
      ),
      true
    );
    assert.equal(
      isPinnedDownloadUrl(
        `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/SHA256SUMS.txt`
      ),
      true
    );
  });

  it('rejects spoofed hosts, HTTP scheme, wrong repo, path traversal, and query/fragment tricks', () => {
    const rejected = [
      'https://evil.example/cashio.apk',
      `http://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android.apk`,
      'https://github.com/other/repo/releases/download/v3.3.0/cashio-v3.3.0-android.apk',
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/../../other/repo/evil.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/%2e%2e/evil.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio.apk?redirect=https://evil.example`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio.apk#evil`,
      `https://user@github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio v3.3.0.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio\t.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio\n.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio\u0000.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio\u007F.apk`,
      `https://github.com/${GITHUB_REPO}/releases/download/`,
      null,
      42,
    ];

    for (const candidate of rejected) {
      assert.equal(
        isPinnedDownloadUrl(candidate),
        false,
        `Expected URL to be rejected: ${String(candidate)}`
      );
    }
  });
});

describe('parseGitHubRelease', () => {
  it('parses valid universal APK, arm64 APK, and SHA256SUMS.txt with normalized digests', () => {
    const parsed = parseGitHubRelease(createValidReleasePayload());

    assert.equal(parsed.isFallback, false);
    assert.equal(parsed.tag, 'v3.3.0');
    assert.equal(parsed.publishedAt, '2026-11-01T12:00:00Z');
    assert.equal(
      parsed.releaseUrl,
      `https://github.com/${GITHUB_REPO}/releases/tag/v3.3.0`
    );
    assert.equal(
      parsed.checksumsUrl,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/SHA256SUMS.txt`
    );

    assert.deepEqual(parsed.artifacts.universal, {
      variant: 'universal',
      label: 'Universal APK',
      badge: 'Recommended',
      filename: 'cashio-v3.3.0-android.apk',
      downloadUrl: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android.apk`,
      sizeBytes: 25_794_970,
      sha256: VALID_HEX_UNIVERSAL,
    });

    assert.deepEqual(parsed.artifacts.arm64, {
      variant: 'arm64',
      label: 'ARM64 Slim APK',
      badge: '64-bit • Smaller',
      filename: 'cashio-v3.3.0-android-arm64.apk',
      downloadUrl: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android-arm64.apk`,
      sizeBytes: 18_350_080,
      sha256: VALID_HEX_ARM64,
    });
  });

  it('handles missing digest as sha256: null while preserving checksumsUrl', () => {
    const payload = createValidReleasePayload({
      assets: [
        {
          name: 'cashio-v3.3.0-android.apk',
          browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android.apk`,
          size: 24_000_000,
        },
        {
          name: 'SHA256SUMS.txt',
          browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/SHA256SUMS.txt`,
          size: 400,
        },
      ],
    });

    const parsed = parseGitHubRelease(payload);
    assert.equal(parsed.isFallback, false);
    assert.equal(parsed.artifacts.universal?.sha256, null);
    assert.equal(
      parsed.checksumsUrl,
      `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/SHA256SUMS.txt`
    );
  });

  it('silently drops assets with spoofed browser_download_url and falls back releaseUrl if unpinned', () => {
    const payload = createValidReleasePayload({
      html_url: 'https://evil.example/fake-release',
      assets: [
        {
          name: 'cashio-v3.3.0-android.apk',
          browser_download_url: 'https://evil.example/cashio.apk',
          size: 24_000_000,
          digest: `sha256:${VALID_HEX_UNIVERSAL}`,
        },
        {
          name: 'cashio-v3.3.0-android-arm64.apk',
          browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/cashio-v3.3.0-android-arm64.apk`,
          size: 18_000_000,
          digest: 'md5:deadbeef',
        },
        {
          name: 'SHA256SUMS.txt',
          browser_download_url: 'http://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/SHA256SUMS.txt',
          size: 200,
        },
      ],
    });

    const parsed = parseGitHubRelease(payload);
    assert.equal(parsed.isFallback, false);
    assert.equal(parsed.releaseUrl, FALLBACK_RELEASE_URL);
    assert.equal(parsed.artifacts.universal, undefined);
    assert.equal(parsed.artifacts.arm64?.sha256, null);
    assert.equal(parsed.checksumsUrl, null);
  });

  it('returns fallback when raw is invalid or no valid APK assets remain', () => {
    const spoofedOnly = createValidReleasePayload({
      assets: [
        {
          name: 'cashio-v3.3.0-android.apk',
          browser_download_url: 'https://github.com/other/repo/releases/download/v3.3.0/cashio.apk',
          size: 1000,
        },
        {
          name: 'SHA256SUMS.txt',
          browser_download_url: `https://github.com/${GITHUB_REPO}/releases/download/v3.3.0/SHA256SUMS.txt`,
          size: 100,
        },
      ],
    });

    for (const badInput of [null, undefined, 'string', [], { assets: 'bad' }, spoofedOnly]) {
      const parsed = parseGitHubRelease(badInput);
      assert.deepEqual(parsed, {
        tag: 'Latest',
        publishedAt: null,
        releaseUrl: FALLBACK_RELEASE_URL,
        checksumsUrl: null,
        artifacts: {},
        isFallback: true,
      });
    }
  });
});

describe('fetchLatestRelease', () => {
  it('returns fallback on HTTP 403 rate-limit, HTTP 500, network throw, and AbortError timeout', async () => {
    const storage = createMemoryStorage();

    const rateLimited = await fetchLatestRelease({
      storage,
      fetchFn: async () =>
        new Response(JSON.stringify({ message: 'API rate limit exceeded' }), {
          status: 403,
        }),
    });
    assert.equal(rateLimited.isFallback, true);
    assert.equal(rateLimited.releaseUrl, FALLBACK_RELEASE_URL);

    const serverError = await fetchLatestRelease({
      storage,
      fetchFn: async () => new Response('Server Error', { status: 500 }),
    });
    assert.equal(serverError.isFallback, true);
    assert.equal(serverError.releaseUrl, FALLBACK_RELEASE_URL);

    const networkError = await fetchLatestRelease({
      storage,
      fetchFn: async () => {
        throw new TypeError('Failed to fetch');
      },
    });
    assert.equal(networkError.isFallback, true);
    assert.equal(networkError.releaseUrl, FALLBACK_RELEASE_URL);

    const timedOut = await fetchLatestRelease({
      storage,
      timeoutMs: 15,
      fetchFn: async (_input, init) =>
        new Promise<Response>((_resolve, reject) => {
          init?.signal?.addEventListener('abort', () => {
            reject(new DOMException('The operation was aborted.', 'AbortError'));
          });
        }),
    });
    assert.equal(timedOut.isFallback, true);
    assert.equal(timedOut.releaseUrl, FALLBACK_RELEASE_URL);
    assert.equal(storage.getItem(RELEASE_CACHE_KEY), null);
  });

  it('uses fresh sessionStorage cache (< 10 min TTL), refreshes when expired, and recovers from corrupt JSON', async () => {
    const storage = createMemoryStorage();
    const t0 = 1_700_000_000_000;
    let fetchCalls = 0;

    const mockFetch: typeof fetch = async (input) => {
      fetchCalls += 1;
      assert.equal(String(input), LATEST_RELEASE_API_URL);
      return new Response(JSON.stringify(createValidReleasePayload()), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    };

    // Initial fetch populates cache
    const first = await fetchLatestRelease({
      fetchFn: mockFetch,
      storage,
      nowMs: t0,
    });
    assert.equal(first.isFallback, false);
    assert.equal(first.tag, 'v3.3.0');
    assert.equal(fetchCalls, 1);

    // Fresh cache (< 10 min) skips fetchFn
    const cached = await fetchLatestRelease({
      fetchFn: async () => {
        throw new Error('fetchFn must not be called while cache is fresh');
      },
      storage,
      nowMs: t0 + RELEASE_CACHE_TTL_MS - 1,
    });
    assert.equal(cached.isFallback, false);
    assert.equal(cached.tag, 'v3.3.0');

    // Expired cache (>= 10 min) refreshes from fetchFn
    const refreshed = await fetchLatestRelease({
      fetchFn: mockFetch,
      storage,
      nowMs: t0 + RELEASE_CACHE_TTL_MS,
    });
    assert.equal(refreshed.isFallback, false);
    assert.equal(fetchCalls, 2);

    // Corrupt cache JSON recovers safely by fetching fresh data
    const corruptStorage = createMemoryStorage({
      [RELEASE_CACHE_KEY]: '{not-valid-json',
    });
    const recovered = await fetchLatestRelease({
      fetchFn: mockFetch,
      storage: corruptStorage,
      nowMs: t0,
    });
    assert.equal(recovered.isFallback, false);
    assert.equal(recovered.tag, 'v3.3.0');
    assert.equal(fetchCalls, 3);
  });
});
