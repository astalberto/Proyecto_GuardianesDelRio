// Tests de reglas de Firestore (CLAUDE.md regla 6).
// Ejecutar desde firebase/:  npm test   (levanta el emulador, corre y lo apaga)
import { after, before, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, orderBy, query, setDoc, where } from 'firebase/firestore';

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
    await setDoc(doc(ctx.firestore(), 'alerts/20261203_jipiro_warning'), {
      riverId: 'jipiro',
      level: 'warning',
      peakFlow: 31.2,
      source: 'geoglows',
    });
    await setDoc(doc(ctx.firestore(), 'config/flood_watch'), { enabled: true, reaches: [] });
    await setDoc(doc(ctx.firestore(), 'riverFlows/jipiro'), { riverId: 'jipiro', order: 3, flows: [0.3] });
    await setDoc(doc(ctx.firestore(), 'publicReports/abc123'), {
      category: 'trash',
      sectorId: 'A1',
      status: 'approved',
    });
    await setDoc(doc(ctx.firestore(), 'users/kid-1'), { alias: 'Nube', role: 'user', provider: 'password' });
    await setDoc(doc(ctx.firestore(), 'progress/kid-1'), { totalPoints: 35 });
    await setDoc(doc(ctx.firestore(), 'progress_events/kid-1_leccion-a_lesson_completed'), {
      uid: 'kid-1',
      points: 30,
    });
    await setDoc(doc(ctx.firestore(), 'reports/kid-1_abc12345'), {
      uid: 'kid-1',
      category: 'trash',
      sectorId: 'A1',
      status: 'received',
    });
    await setDoc(doc(ctx.firestore(), 'reports/kid-2_xyz12345'), {
      uid: 'kid-2',
      category: 'smell',
      sectorId: 'B2',
      status: 'approved',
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

// Perfil (ADR-0026): solo su dueño lo lee; lo escribe solo el backend (POST/PATCH/DELETE /me).
describe('users', () => {
  test('un usuario lee su propio perfil', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertSucceeds(getDoc(doc(db, 'users/kid-1')));
  });

  test('nadie lee el perfil de otro, ni un admin', async () => {
    const kid = env.authenticatedContext('kid-2').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [kid, admin]) {
      await assertFails(getDoc(doc(db, 'users/kid-1')));
    }
  });

  test('no se listan los perfiles', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertFails(getDocs(collection(db, 'users')));
  });

  test('sin sesión no se lee ningún perfil', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'users/kid-1')));
  });

  test('nadie escribe perfiles desde la app: ni el alias, ni el rol, ni el dueño', async () => {
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [kid, admin]) {
      await assertFails(setDoc(doc(db, 'users/kid-1'), { alias: 'Otro' }, { merge: true }));
      await assertFails(setDoc(doc(db, 'users/kid-1'), { role: 'admin' }, { merge: true }));
      await assertFails(setDoc(doc(db, 'users/kid-9'), { alias: 'Nuevo', role: 'user' }));
    }
    await assertFails(deleteDoc(doc(kid, 'users/kid-1')));
  });
});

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

// Reportes (ADR-0025): cada uno lee los suyos; los crea y modera solo el backend.
describe('reports', () => {
  test('un usuario lee su propio reporte', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertSucceeds(getDoc(doc(db, 'reports/kid-1_abc12345')));
  });

  test('un usuario lista sus reportes filtrando por su uid', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertSucceeds(getDocs(query(collection(db, 'reports'), where('uid', '==', 'kid-1'))));
  });

  test('no se leen reportes de otro, ni aprobados', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertFails(getDoc(doc(db, 'reports/kid-2_xyz12345')));
    await assertFails(getDocs(query(collection(db, 'reports'), where('uid', '==', 'kid-2'))));
  });

  test('no se listan todos los reportes', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertFails(getDocs(collection(db, 'reports')));
  });

  test('sin sesión no se lee ningún reporte', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'reports/kid-1_abc12345')));
  });

  test('nadie crea ni cambia reportes desde la app, ni el dueño ni admin', async () => {
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [kid, admin]) {
      await assertFails(setDoc(doc(db, 'reports/kid-1_abc12345'), { uid: 'kid-1', status: 'approved' }));
      await assertFails(setDoc(doc(db, 'reports/kid-1_nuevo123'), { uid: 'kid-1', status: 'received' }));
    }
  });
});

describe('publicReports', () => {
  test('cualquiera con sesión, invitado incluido, lee la capa del mapa', async () => {
    const guest = env.authenticatedContext('guest-1', { firebase: { sign_in_provider: 'anonymous' } }).firestore();
    const kid = env.authenticatedContext('kid-1').firestore();
    for (const db of [guest, kid]) {
      await assertSucceeds(getDoc(doc(db, 'publicReports/abc123')));
      await assertSucceeds(getDocs(collection(db, 'publicReports')));
    }
  });

  test('sin sesión no se lee', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'publicReports/abc123')));
  });

  test('nadie lo escribe desde la app, ni admin', async () => {
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [kid, admin]) {
      await assertFails(setDoc(doc(db, 'publicReports/abc123'), { status: 'rejected' }));
      await assertFails(setDoc(doc(db, 'publicReports/falso'), { status: 'approved' }));
      await assertFails(deleteDoc(doc(db, 'publicReports/abc123')));
    }
  });
});

describe('alerts', () => {
  test('cualquiera con sesión, invitado incluido, lee y lista las alertas', async () => {
    const guest = env.authenticatedContext('guest-1', { firebase: { sign_in_provider: 'anonymous' } }).firestore();
    const kid = env.authenticatedContext('kid-1').firestore();
    for (const db of [guest, kid]) {
      await assertSucceeds(getDoc(doc(db, 'alerts/20261203_jipiro_warning')));
      await assertSucceeds(getDocs(collection(db, 'alerts')));
    }
  });

  test('sin sesión no se leen alertas', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'alerts/20261203_jipiro_warning')));
  });

  test('nadie crea, cambia ni borra alertas desde la app, ni admin', async () => {
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [kid, admin]) {
      await assertFails(setDoc(doc(db, 'alerts/20261203_jipiro_warning'), { level: 'watch' }));
      await assertFails(setDoc(doc(db, 'alerts/falsa'), { level: 'warning' }));
      await assertFails(deleteDoc(doc(db, 'alerts/20261203_jipiro_warning')));
    }
  });

  test('los tramos y umbrales de config/flood_watch no se leen desde la app', async () => {
    const db = env.authenticatedContext('kid-1').firestore();
    await assertFails(getDoc(doc(db, 'config/flood_watch')));
  });
});

describe('riverFlows', () => {
  test('cualquiera con sesión, invitado incluido, lee el caudal de los tramos', async () => {
    const guest = env.authenticatedContext('guest-1', { firebase: { sign_in_provider: 'anonymous' } }).firestore();
    const kid = env.authenticatedContext('kid-1').firestore();
    for (const db of [guest, kid]) {
      await assertSucceeds(getDoc(doc(db, 'riverFlows/jipiro')));
      await assertSucceeds(getDocs(query(collection(db, 'riverFlows'), orderBy('order'))));
    }
  });

  test('sin sesión no se lee', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'riverFlows/jipiro')));
  });

  test('nadie cambia el caudal desde la app, ni admin', async () => {
    const kid = env.authenticatedContext('kid-1').firestore();
    const admin = env.authenticatedContext('admin-1', { role: 'admin' }).firestore();
    for (const db of [kid, admin]) {
      await assertFails(setDoc(doc(db, 'riverFlows/jipiro'), { flows: [99] }));
      await assertFails(setDoc(doc(db, 'riverFlows/falso'), { flows: [99] }));
      await assertFails(deleteDoc(doc(db, 'riverFlows/jipiro')));
    }
  });
});
