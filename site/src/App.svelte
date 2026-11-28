<script lang="ts">
  import Navbar from './components/layout/Navbar.svelte';
  import PhoneMockup from './components/phone/PhoneMockup.svelte';
  import HeroSection from './components/sections/HeroSection.svelte';
  import { createDemoController } from './lib/demo/demoScript';
  import { fetchLatestRelease, type ReleaseInfo } from './lib/releases/githubReleases';
  import { applyThemeToDocument, themeStore } from './lib/theme/themeStore.svelte';

  const demoController = createDemoController({ initialTab: 'home' });

  let release = $state<ReleaseInfo | null>(null);

  $effect(() => {
    void themeStore.preset;
    void themeStore.mode;
    applyThemeToDocument(document.documentElement, themeStore);
  });

  $effect(() => {
    let cancelled = false;
    fetchLatestRelease().then((info) => {
      if (!cancelled) {
        release = info;
      }
    });
    return () => {
      cancelled = true;
    };
  });
</script>

<div class="min-h-screen bg-bg-primary text-text-primary flex flex-col">
  <Navbar theme={themeStore} {release} />

  <main class="flex-1">
    <HeroSection {release} />

    <section
      id="demo"
      aria-label="Interactive Cash-IO App Preview"
      class="scroll-mt-24 px-4 sm:px-6 pb-20 flex flex-col items-center justify-center"
    >
      <PhoneMockup controller={demoController} theme={themeStore} />
    </section>
  </main>
</div>
