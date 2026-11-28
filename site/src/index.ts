import { mount } from 'svelte';
import './app.css';
import App from './App.svelte';

const target = document.getElementById('root');

if (!target) {
  throw new Error('Root mount element "#root" was not found.');
}

const app = mount(App, {
  target,
});

export default app;
