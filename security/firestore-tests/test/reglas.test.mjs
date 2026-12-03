// Pruebas de seguridad de firestore.rules usando el emulador de Firebase
// ana   = usuaria normal, dueña de sus datos
// beto   = otro usuario con cuenta que quiere ver o cambiar lo de ana (T-01)
// anonimo = alguien sin sesion que le pega directo a la API (T-01)

import { readFileSync } from 'node:fs';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, addDoc,
  collection, query, where, getDocs,
} from 'firebase/firestore';

// Por defecto usamos nuestras reglas, con reglas se puede cargar otro archivo
const archivo = process.env.REGLAS || '../../../firestore.rules';
const reglas = readFileSync(new URL(archivo, import.meta.url), 'utf8');

let env;
const ana = () => env.authenticatedContext('ana').firestore();
const beto = () => env.authenticatedContext('beto').firestore();
const anonimo = () => env.unauthenticatedContext().firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-gymbook',
    firestore: { rules: reglas, host: '127.0.0.1', port: 8080 },
  });
});

after(async () => {
  await env.cleanup();
});

// Antes de cada prueba limpiamos la base y metemos datos de ana
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/ana'), { nombre: 'Ana', correo: 'ana@correo.com' });
    await setDoc(doc(db, 'users/ana/sessions/s1'), { durationMinutes: 40 });
    await setDoc(doc(db, 'rutinas/r1'), { uid: 'ana', title: 'Pierna', exerciseIds: ['e1'] });
    await setDoc(doc(db, 'historial_series/h1'), { uid: 'ana', exerciseId: 'e1', peso: '80' });
    await setDoc(doc(db, 'progreso_ejercicios/ana_e1'), { uid: 'ana', exerciseId: 'e1', peso: '80' });
  });
});

describe('Ataques (todos deben fallar)', () => {
  it('anonimo no puede leer las rutinas', async () => {
    await assertFails(getDocs(collection(anonimo(), 'rutinas')));
  });

  it('anonimo no puede leer el perfil de ana', async () => {
    await assertFails(getDoc(doc(anonimo(), 'users/ana')));
  });

  it('beto no puede leer el perfil de ana', async () => {
    await assertFails(getDoc(doc(beto(), 'users/ana')));
  });

  it('beto no puede leer las sesiones de ana', async () => {
    await assertFails(getDocs(collection(beto(), 'users/ana/sessions')));
  });

  it('beto no puede leer la rutina de ana', async () => {
    await assertFails(getDoc(doc(beto(), 'rutinas/r1')));
  });

  it('beto no puede editar la rutina de ana', async () => {
    await assertFails(updateDoc(doc(beto(), 'rutinas/r1'), { title: 'hackeado' }));
  });

  it('beto no puede borrar la rutina de ana', async () => {
    await assertFails(deleteDoc(doc(beto(), 'rutinas/r1')));
  });

  it('beto no puede crear una rutina a nombre de ana', async () => {
    await assertFails(addDoc(collection(beto(), 'rutinas'), {
      uid: 'ana', title: 'Falsa', exerciseIds: ['e1'],
    }));
  });

  it('beto no puede leer el historial de ana', async () => {
    await assertFails(getDoc(doc(beto(), 'historial_series/h1')));
  });

  it('beto no puede cambiar el progreso de ana', async () => {
    await assertFails(setDoc(doc(beto(), 'progreso_ejercicios/ana_e1'), {
      uid: 'beto', exerciseId: 'e1', peso: '999',
    }));
  });

  it('ana no puede pasarle su rutina a beto', async () => {
    await assertFails(updateDoc(doc(ana(), 'rutinas/r1'), { uid: 'beto' }));
  });

  it('no se puede guardar una rutina con nombre de mas de 40 letras', async () => {
    await assertFails(addDoc(collection(ana(), 'rutinas'), {
      uid: 'ana', title: 'a'.repeat(41), exerciseIds: ['e1'],
    }));
  });
});

describe('Uso normal de la app (todo debe funcionar)', () => {
  it('ana lee y edita su perfil', async () => {
    await assertSucceeds(getDoc(doc(ana(), 'users/ana')));
    await assertSucceeds(setDoc(doc(ana(), 'users/ana'), { apodo: 'anita' }, { merge: true }));
  });

  it('ana crea, edita y borra su rutina', async () => {
    const ref = await assertSucceeds(addDoc(collection(ana(), 'rutinas'), {
      uid: 'ana', title: 'Pecho', exerciseIds: ['e1', 'e2'],
    }));
    await assertSucceeds(updateDoc(ref, { title: 'Pecho y triceps' }));
    await assertSucceeds(deleteDoc(ref));
  });

  it('ana ve la lista de sus rutinas', async () => {
    const q = query(collection(ana(), 'rutinas'), where('uid', '==', 'ana'));
    await assertSucceeds(getDocs(q));
  });

  it('ana guarda una serie y su ultimo peso', async () => {
    await assertSucceeds(addDoc(collection(ana(), 'historial_series'), {
      uid: 'ana', exerciseId: 'e2', peso: '60',
    }));
    await assertSucceeds(setDoc(doc(ana(), 'progreso_ejercicios/ana_e2'), {
      uid: 'ana', exerciseId: 'e2', peso: '60',
    }));
    await assertSucceeds(setDoc(doc(ana(), 'progreso_ejercicios/ana_e1'), {
      uid: 'ana', exerciseId: 'e1', peso: '85',
    }));
  });

  it('ana ve un ejercicio que todavia no tiene progreso', async () => {
    await assertSucceeds(getDoc(doc(ana(), 'progreso_ejercicios/ana_e9')));
  });

  it('ana puede borrar todos sus datos (eliminar cuenta)', async () => {
    const db = ana();
    await assertSucceeds(getDocs(query(collection(db, 'historial_series'), where('uid', '==', 'ana'))));
    await assertSucceeds(getDocs(query(collection(db, 'progreso_ejercicios'), where('uid', '==', 'ana'))));
    await assertSucceeds(getDocs(collection(db, 'users/ana/sessions')));
    await assertSucceeds(deleteDoc(doc(db, 'users/ana/sessions/s1')));
    await assertSucceeds(deleteDoc(doc(db, 'users/ana')));
  });
});
