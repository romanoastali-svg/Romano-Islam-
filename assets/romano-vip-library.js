(() => {
  'use strict';

  const api = 'https://tvrssnhqmcthptusyynk.supabase.co';
  const publicKey = 'sb_publishable_Z7qgxUiOmOzWMOltfs86EQ_YmHPmGBt';
  let clientPromise;

  function client() {
    clientPromise ||= (async () => {
      if (!window.supabase?.createClient) {
        await new Promise((resolve, reject) => {
          const script = document.createElement('script');
          script.src = 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2';
          script.onload = resolve;
          script.onerror = reject;
          document.head.append(script);
        });
      }
      return window.supabase.createClient(api, publicKey, {auth: {detectSessionInUrl: false}});
    })().catch(error => {
      clientPromise = undefined;
      throw error;
    });
    return clientPromise;
  }

  async function rpc(name, args) {
    const {data, error} = await (await client()).rpc(name, args);
    if (error) throw error;
    return data;
  }

  function action(className) {
    const link = document.createElement('a');
    link.textContent = 'Prijavi se';
    if (className) link.className = className;
    link.style.setProperty('background', '#e1c47f', 'important');
    link.style.setProperty('color', '#102c26', 'important');
    link.style.setProperty('border-color', '#b9954d', 'important');
    const current = new URL(location.href);
    const next = new URL('/prijava.html', current);
    if (current.protocol === 'https:') next.searchParams.set('povratak', current.pathname + current.search + current.hash);
    link.href = next.href;
    return link;
  }

  window.RomanoVipLibrary = Object.freeze({client, rpc, action, previewPages: 20});
})();
