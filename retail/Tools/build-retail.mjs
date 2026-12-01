import { DatabaseSync } from 'node:sqlite';
import { mkdir, mkdtemp, readFile, rename, rm, rmdir, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { buildFixture } from './retail-fixture.mjs';

const [databaseArg, csvArg] = process.argv.slice(2);
if (!databaseArg) {
  throw new Error('Usage: node build-retail.mjs <Retail.sqlite> [csv-export-directory]');
}

const databasePath = resolve(databaseArg);
const schema = await readFile(new URL('./retail-schema.sql', import.meta.url), 'utf8');
await mkdir(dirname(databasePath), { recursive: true });
const tempDir = await mkdtemp(join(dirname(databasePath), '.retail-build-'));
const stagingPath = join(tempDir, 'Retail.sqlite');

function loadFixture(database) {
  const fixture = buildFixture();
  database.exec('PRAGMA foreign_keys = ON; BEGIN;');
  try {
    database.exec(schema);
    for (const table of ['Customers', 'Products', 'Regions', 'Orders', 'InventorySnapshots']) {
      const rows = fixture[table];
      const fields = Object.keys(rows[0]);
      const parameters = fields.map(() => '?').join(', ');
      const insert = database.prepare(`INSERT INTO ${table} (${fields.join(', ')}) VALUES (${parameters})`);
      for (const row of rows) insert.run(...fields.map(field => row[field]));
    }
    const integrity = database.prepare('PRAGMA integrity_check').get();
    if (integrity.integrity_check !== 'ok' || database.prepare('PRAGMA foreign_key_check').all().length) {
      throw new Error('Retail snapshot integrity check failed');
    }
    database.exec('COMMIT;');
  } catch (error) {
    database.exec('ROLLBACK;');
    throw error;
  }
}

async function writeViewCsv(database, outputDirectory) {
  const exports = [
    ['RetailScorecard', 'SELECT * FROM RetailScorecard'],
    ['RetailRegionalRevenue', 'SELECT * FROM RetailRegionalRevenue ORDER BY Period, Region']
  ];
  const encode = value => {
    if (value == null) return '';
    const text = String(value);
    return /[",\r\n]/.test(text) ? `"${text.replaceAll('"', '""')}"` : text;
  };
  await mkdir(outputDirectory, { recursive: true });
  for (const [name, query] of exports) {
    const rows = database.prepare(query).all();
    const fields = Object.keys(rows[0]);
    const lines = [fields.join(','), ...rows.map(row => fields.map(field => encode(row[field])).join(','))];
    await writeFile(join(outputDirectory, `${name}.csv`), `${lines.join('\n')}\n`, 'utf8');
  }
}

try {
  const database = new DatabaseSync(stagingPath);
  try {
    loadFixture(database);
    if (csvArg) await writeViewCsv(database, resolve(csvArg));
  } finally {
    database.close();
  }
  await rename(stagingPath, databasePath);
} finally {
  for (const suffix of ['', '-journal', '-shm', '-wal']) {
    await rm(`${stagingPath}${suffix}`, { force: true });
  }
  await rmdir(tempDir);
}
