// Engines load only when scanning starts. Document bytes stay in this browser.
(() => {
  let enginePromise;
  async function engines() {
    if (!enginePromise) enginePromise = import('https://cdn.jsdelivr.net/npm/tesseract.js@6.0.1/dist/tesseract.esm.min.js')
      .catch(error => { enginePromise = null; throw error; });
    return enginePromise;
  }
  window.quizMaterialScan = async (bytes, extension, nepali) => {
    let worker, document, task, stopped = false;
    const checkActive = () => { if (stopped) throw new Error('Scanning stopped'); };
    const urls = [];
    const recognize = async image => {
      if (!worker) {
        const { default: Tesseract } = await engines();
        checkActive();
        worker = await Tesseract.createWorker(nepali ? 'eng+nep' : 'eng', 1, {
          workerPath: 'https://cdn.jsdelivr.net/npm/tesseract.js@6.0.1/dist/worker.min.js',
          corePath: 'https://cdn.jsdelivr.net/npm/tesseract.js-core@6.0.0',
        });
        if (stopped) { await worker.terminate(); checkActive(); }
      }
      const { data } = await worker.recognize(image);
      return data.text;
    };
    let timer;
    const scan = async () => {
      if (extension !== 'pdf') {
        const url = URL.createObjectURL(new Blob([bytes], { type: `image/${extension === 'jpg' ? 'jpeg' : extension}` }));
        urls.push(url);
        // Bound decompressed images before passing them to OCR.
        const bitmap = await createImageBitmap(new Blob([bytes]));
        try {
          if (bitmap.width * bitmap.height > 24000000) throw new Error('Image too large');
        } finally { bitmap.close(); }
        checkActive();
        return recognize(url);
      }
      const pdfjs = await import('https://cdn.jsdelivr.net/npm/pdfjs-dist@5.4.149/build/pdf.min.mjs');
      checkActive();
      pdfjs.GlobalWorkerOptions.workerSrc = 'https://cdn.jsdelivr.net/npm/pdfjs-dist@5.4.149/build/pdf.worker.min.mjs';
      task = pdfjs.getDocument({ data: bytes, isEvalSupported: false });
      document = await task.promise;
      checkActive();
      if (document.numPages > 10) throw new Error('PDF exceeds 10 pages');
      const pages = [];
      for (let index = 1; index <= document.numPages; index++) {
        checkActive();
        const page = await document.getPage(index);
        try {
          const content = await page.getTextContent();
          let text = content.items.map(item => item.str + (item.hasEOL ? '\n' : ' ')).join('');
          if (text.trim().length < 20) {
            const base = page.getViewport({ scale: 1 });
            const viewport = page.getViewport({ scale: 2000 / Math.max(base.width, base.height) });
            const canvas = window.document.createElement('canvas');
            canvas.width = Math.ceil(viewport.width);
            canvas.height = Math.ceil(viewport.height);
            await page.render({ canvasContext: canvas.getContext('2d'), viewport }).promise;
            text = await recognize(canvas);
            canvas.width = canvas.height = 0;
          }
          pages.push(text);
          if (pages.join('\n').length > 12000) throw new Error('Document too long');
        } finally { page.cleanup(); }
      }
      return pages.join('\n\n');
    };
    try {
      return await Promise.race([scan(), new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error('Scanning timed out')), 180000);
      })]);
    } finally {
      stopped = true;
      clearTimeout(timer);
      if (worker) await worker.terminate();
      if (task) await task.destroy();
      urls.forEach(url => URL.revokeObjectURL(url));
    }
  };
})();
