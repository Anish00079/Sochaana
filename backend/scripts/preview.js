import express from 'express';
import { fileURLToPath } from 'node:url';
import { existsSync } from 'node:fs';
const directory = fileURLToPath(new URL('../../mobile/build/web/', import.meta.url));
if (!existsSync(`${directory}/index.html`)) throw new Error('Build the browser app first: cd mobile; flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=http://127.0.0.1:3000');
const app = express();
app.use(express.static(directory));
app.listen(5173, '127.0.0.1', () => console.log('SochaaNaa! preview: http://127.0.0.1:5173'));
