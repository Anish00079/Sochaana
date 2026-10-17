(() => {
  const loading = document.querySelector('#app-loading');
  const status = document.querySelector('#loading-status');
  const help = document.querySelector('#loading-help');
  let ready = false;
  const showHelp = () => {
    if (ready) return;
    status.textContent = 'This is taking longer than usual. Check your connection, or try opening the app again.';
    help.hidden = false;
  };
  const timeout = setTimeout(showHelp, 45000);
  window.addEventListener('flutter-first-frame', () => {
    ready = true;
    clearTimeout(timeout);
    loading.remove();
  }, { once: true });
  window.addEventListener('error', event => {
    if (event.target?.id === 'flutter-bootstrap') showHelp();
  }, true);
})();
