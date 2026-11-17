// Tests de reglas de Firestore (CLAUDE.md regla 6).
// Ejecutar desde firebase/:  npm test   (levanta el emulador, corre y lo apaga)
import { after, before, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';

const PROJECT_ID = 'demo-guardianes-rules';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'sectors/A1'), { id: 'A1', zoneId: 'sur' });
  });
});

after(async () => {
  await env?.cleanup();
});

describe('sectors', () => {
  test('un usuario autenticado puede leer', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertSucceeds(getDoc(doc(db, 'sectors/A1')));
  });

  test('un usuario sin autenticar no puede leer', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'sectors/A1')));
  });

  test('nadie puede escribir, ni autenticado ni admin', async () => {
    const anon = env.unauthenticatedContext().firestore();
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [anon, kid, admin]) {
      await assertFails(setDoc(doc(db, 'sectors/A1'), { name: 'hackeado' }));
      await assertFails(setDoc(doc(db, 'sectors/Z9'), { name: 'nuevo' }));
    }
  });
});
