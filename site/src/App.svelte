<script lang="ts">
  import CashIOLogo from './components/brand/CashIOLogo.svelte';
  import PhoneMockup from './components/phone/PhoneMockup.svelte';
  import { createDemoController } from './lib/demo/demoScript';
  import { applyThemeToDocument, themeStore } from './lib/theme/themeStore.svelte';

  const demoController = createDemoController({ initialTab: 'home' });

  $effect(() => {
    void themeStore.preset;
    void themeStore.mode;
    applyThemeToDocument(document.documentElement, themeStore);
  });
</script>

<main
  class="min-h-screen bg-bg-primary text-text-primary flex flex-col items-center justify-center gap-6 px-4 py-10"
>
  <header class="flex flex-col items-center text-center gap-2">
    <CashIOLogo size="lg" showSubtitle={true} />
  </header>

  <PhoneMockup controller={demoController} theme={themeStore} />
</main>
