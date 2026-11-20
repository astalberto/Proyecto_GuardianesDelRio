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
  { collection: 'lessons', id: 'leccion-a', data: { id: 'leccion-a', title: 'El parque' } },
  {
    collection: 'lessons/leccion-a/questions',
    id: 'q-1',
    data: { id: 'q-1', correctIndex: 1 },
  },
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
    await setDoc(doc(ctx.firestore(), 'progress/kid-1'), { totalPoints: 35 });
    await setDoc(doc(ctx.firestore(), 'progress_events/kid-1_leccion-a_lesson_completed'), {
      uid: 'kid-1',
      points: 30,
    });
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

// Progreso de Gotas XP (ADR-0022): lo escribe solo el backend con el Admin SDK.
describe('progress', () => {
  test('un usuario lee su propio progreso', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertSucceeds(getDoc(doc(db, 'progress/kid-1')));
  });

  test('un usuario no lee el progreso de otro', async () => {
    const db = env.authenticatedContext('kid-2').firestore();
    await assertFails(getDoc(doc(db, 'progress/kid-1')));
  });

  test('sin sesión no se lee ningún progreso', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'progress/kid-1')));
  });

  test('nadie escribe progreso, ni el dueño ni admin', async () => {
    const anon = env.unauthenticatedContext().firestore();
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [anon, kid, admin]) {
      await assertFails(setDoc(doc(db, 'progress/kid-1'), { totalPoints: 9999 }));
      await assertFails(setDoc(doc(db, 'progress/kid-9'), { totalPoints: 9999 }));
    }
  });

  test('los eventos procesados no se leen ni se escriben desde la app', async () => {
    const kid = env.authenticatedContext('kid-1').firestore();
    const ref = doc(kid, 'progress_events/kid-1_leccion-a_lesson_completed');
    await assertFails(getDoc(ref));
    await assertFails(setDoc(ref, { uid: 'kid-1', points: 9999 }));
  });
});
