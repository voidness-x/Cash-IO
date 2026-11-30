<script lang="ts">
  import Footer from './components/layout/Footer.svelte';
  import Navbar from './components/layout/Navbar.svelte';
  import DownloadSection from './components/sections/DownloadSection.svelte';
  import EcosystemFlowSection from './components/sections/EcosystemFlowSection.svelte';
  import HeroSection from './components/sections/HeroSection.svelte';
  import PhoneShowcaseSection from './components/sections/PhoneShowcaseSection.svelte';
  import SecuritySection from './components/sections/SecuritySection.svelte';
  import TechStackSection from './components/sections/TechStackSection.svelte';
  import { createDemoController } from './lib/demo/demoScript';
  import { initSmoothScroll } from './lib/motion/smoothScroll';
  import { fetchLatestRelease, type ReleaseInfo } from './lib/releases/githubReleases';
  import { applyThemeToDocument, themeStore } from './lib/theme/themeStore.svelte';

  const demoController = createDemoController({ initialTab: 'home' });

  let release = $state<ReleaseInfo | null>(null);
  let releaseLoading = $state<boolean>(true);

  $effect(() => {
    void themeStore.preset;
    void themeStore.mode;
    applyThemeToDocument(document.documentElement, themeStore);
  });

  $effect(() => {
    return initSmoothScroll({ damping: 10.5, wheelMultiplier: 1.15 });
  });

  $effect(() => {
    let cancelled = false;
    fetchLatestRelease()
      .then((info) => {
        if (!cancelled) {
          release = info;
        }
      })
      .finally(() => {
        if (!cancelled) {
          releaseLoading = false;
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
    <PhoneShowcaseSection controller={demoController} theme={themeStore} />
    <EcosystemFlowSection />
    <TechStackSection />
    <SecuritySection />
    <DownloadSection {release} loading={releaseLoading} />
  </main>

  <Footer />
</div>
