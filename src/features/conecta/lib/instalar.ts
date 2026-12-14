import { useEffect, useState } from 'react';

interface BeforeInstallPromptEvent extends Event { prompt: () => Promise<void>; userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }> }
declare global { interface Window { __conectaInstalar?: BeforeInstallPromptEvent | null } }

// O evento pode chegar antes de o React montar: guardado globalmente desde o carregamento do módulo.
if (typeof window !== 'undefined') {
  window.addEventListener('beforeinstallprompt', (e) => { e.preventDefault(); window.__conectaInstalar = e as BeforeInstallPromptEvent; window.dispatchEvent(new Event('conecta-instalavel')); });
  window.addEventListener('appinstalled', () => { window.__conectaInstalar = null; window.dispatchEvent(new Event('conecta-instalavel')); });
}

export const rodandoComoApp = () =>
  typeof window !== 'undefined' && (window.matchMedia('(display-mode: standalone)').matches || (navigator as unknown as { standalone?: boolean }).standalone === true);
export const ehIOS = () => typeof navigator !== 'undefined' && /iphone|ipad|ipod/i.test(navigator.userAgent);

/** Estado de instalação do app: 'nativo' (Chrome/Android/desktop), 'ios' (instruções), 'instalado' ou 'indisponivel'. */
export function useInstalarApp() {
  const [, setTick] = useState(0);
  useEffect(() => {
    const f = () => setTick((t) => t + 1);
    window.addEventListener('conecta-instalavel', f);
    return () => window.removeEventListener('conecta-instalavel', f);
  }, []);
  const modo: 'nativo' | 'ios' | 'instalado' | 'indisponivel' =
    rodandoComoApp() ? 'instalado' : window.__conectaInstalar ? 'nativo' : ehIOS() ? 'ios' : 'indisponivel';
  async function instalar() {
    const e = window.__conectaInstalar;
    if (!e) return false;
    await e.prompt();
    const r = await e.userChoice;
    if (r.outcome === 'accepted') window.__conectaInstalar = null;
    setTick((t) => t + 1);
    return r.outcome === 'accepted';
  }
  return { modo, instalar };
}
