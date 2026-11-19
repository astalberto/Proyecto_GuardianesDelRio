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

// Contenido editorial del periódico: lo lee la app con sesión y solo lo escribe
// el backend (el Admin SDK no pasa por estas reglas). Cada colección recibe las
// mismas tres pruebas.
const EDITORIAL = [
  { collection: 'zones', id: 'sur', data: { id: 'sur', name: 'Zona Sur' } },
  { collection: 'sectors', id: 'A1', data: { id: 'A1', zoneId: 'sur' } },
  { collection: 'games', id: 'A5', data: { id: 'A5', zoneId: 'sur' } },
  { collection: 'content', id: 'home', data: { title: 'Inicio' } },
];

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    for (const { collection, id, data } of EDITORIAL) {
      await setDoc(doc(ctx.firestore(), `${collection}/${id}`), data);
    }
  });
});

after(async () => {
  await env?.cleanup();
});

for (const { collection, id } of EDITORIAL) {
  describe(collection, () => {
    test('un usuario autenticado puede leer', async () => {
      const db = env.authenticatedContext('kid-1').firestore();
      await assertSucceeds(getDoc(doc(db, `${collection}/${id}`)));
    });

    test('un usuario sin autenticar no puede leer', async () => {
      const db = env.unauthenticatedContext().firestore();
      await assertFails(getDoc(doc(db, `${collection}/${id}`)));
    });

    test('nadie puede escribir, ni autenticado ni admin', async () => {
      const anon = env.unauthenticatedContext().firestore();
      const kid = env.authenticatedContext('kid-1').firestore();
      const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
      for (const db of [anon, kid, admin]) {
        await assertFails(setDoc(doc(db, `${collection}/${id}`), { name: 'hackeado' }));
        await assertFails(setDoc(doc(db, `${collection}/Z9`), { name: 'nuevo' }));
      }
    });
  });
}
