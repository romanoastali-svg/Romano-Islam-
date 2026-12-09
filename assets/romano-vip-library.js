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
    link.textContent = 'Loguj se';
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

/* ROMANO ISLAM: library reader protection only. */
(() => {
  'use strict';
  const selector = '#hj-text, #hj-word-results, #enc-text, #ri-history-frame article, #ri-history-results';
  const editable = 'input, textarea, select, button, a, [contenteditable="true"]';
  const style = document.createElement('style');
  style.id = 'ri-library-protection';
  style.textContent = `
    :is(${selector}) { -webkit-user-select:none!important; user-select:none!important; -webkit-touch-callout:none; }
    :is(${selector}) :is(${editable}) { -webkit-user-select:auto!important; user-select:auto!important; -webkit-touch-callout:default; }
    :is(#hj-text,#enc-text,#ri-history-frame article) {
      background-image:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='310' height='180'%3E%3Ctext x='22' y='110' transform='rotate(-25 155 90)' font-family='sans-serif' font-size='20' font-weight='bold' fill='%23c9a85d' fill-opacity='.16'%3EROMANO ISLAM%3C/text%3E%3C/svg%3E") !important;
      background-repeat:repeat!important;
    }
    @media print { :is(${selector}) { display:none!important; } }
  `;
  document.head.append(style);
  function protectedTarget(event) {
    const target = event.target instanceof Element ? event.target : event.target?.parentElement;
    return !!target?.closest(selector) && !target.closest(editable);
  }
  function protectedSelection() {
    const selection = document.getSelection();
    if (!selection || selection.isCollapsed) return false;
    for (let i=0; i<selection.rangeCount; i++) {
      const range=selection.getRangeAt(i);
      if ([...document.querySelectorAll(selector)].some(node => range.intersectsNode(node))) return true;
    }
    return false;
  }
  for(const name of ['copy','cut']) document.addEventListener(name, event => {
    if (protectedTarget(event) || protectedSelection()) {
      event.preventDefault();
      event.stopImmediatePropagation();
    }
  }, true);
  for(const name of ['contextmenu','dragstart','selectstart']) document.addEventListener(name,event => {
    if(protectedTarget(event)) event.preventDefault();
  },true);
})();
