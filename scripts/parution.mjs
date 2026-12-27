// Publie le prochain texte de content/file-attente : il passe en tête des articles.
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const queueDir = path.join(root, 'content/file-attente');
const articlesDir = path.join(root, 'content/articles');
const list = async dir => (await fs.readdir(dir).catch(() => [])).filter(name => name.endsWith('.md')).sort();
const queue = await list(queueDir);
if (!queue.length) {
  console.log('::warning::La file d’attente de la Gazette est vide. Rien à publier.');
  process.exit(0);
}
const orderLine = /^order:\s*(\d+)\s*$/m;
let highest = 0;
for (const name of await list(articlesDir)) {
  highest = Math.max(highest, Number((await fs.readFile(path.join(articlesDir, name), 'utf8')).match(orderLine)?.[1] || 0));
}
const source = await fs.readFile(path.join(queueDir, queue[0]), 'utf8');
if (!orderLine.test(source)) throw new Error(`order manquant : ${queue[0]}`);
const slug = source.match(/^slug:\s*"?([a-z0-9-]+)"?\s*$/m)?.[1];
if (!slug) throw new Error(`slug manquant : ${queue[0]}`);
await fs.writeFile(path.join(articlesDir, `${slug}.md`), source.replace(orderLine, `order: ${highest + 1}`), { flag: 'wx' });
await fs.unlink(path.join(queueDir, queue[0]));
const left = queue.length - 1;
console.log(`Paru : ${slug}. Encore ${left} en attente.`);
if (left < 3) console.log(`::warning::Il reste ${left} texte(s) dans la file d’attente de la Gazette.`);
