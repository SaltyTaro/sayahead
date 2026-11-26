// Visits (a board per clinic visit) and their handout PDFs, in IndexedDB on this device.
import { del, get, set } from 'idb-keyval';
import samplePdfUrl from '@shared/sample/clinic-handout.pdf?url';
import type { VisitBoard } from '../core/models';
import { createStore, useStore } from '../lib/store';
import { resources } from '../resources';

export type VisitOrigin = 'sample' | 'pdf' | 'code';

export interface Visit {
  id: string;
  title: string;
  board: VisitBoard;
  origin: VisitOrigin;
  createdAt: number;
  updatedAt: number;
  pdfName?: string;
  pdfBytes?: number;
  pdfPages?: number;
  /** How the board was built in the cloud. */
  build?: { millis: number; model: string };
  /** The latest share code, if the board was sent to another device. */
  share?: { code: string; expiresAt: number };
}

const KEY = 'sayahead:visits:v1';
const pdfKey = (id: string) => `sayahead:pdf:${id}`;

export const SAMPLE_ID = 'sample';

export function sampleVisit(now = Date.now()): Visit {
  return {
    id: SAMPLE_ID,
    title: resources.sampleBoard.title,
    board: structuredClone(resources.sampleBoard),
    origin: 'sample',
    createdAt: now,
    updatedAt: now,
    pdfName: 'clinic-handout.pdf',
    pdfPages: 4,
  };
}

const store = createStore<{ loaded: boolean; visits: Visit[] }>({ loaded: false, visits: [] });

let loading: Promise<void> | undefined;

export function loadVisits(): Promise<void> {
  loading ??= (async () => {
    let saved: Visit[] = [];
    try {
      saved = (await get<Visit[]>(KEY)) ?? [];
    } catch {
      // Private windows can refuse IndexedDB; the app still works for this session.
    }
    if (!saved.some((v) => v.id === SAMPLE_ID)) saved = [sampleVisit(), ...saved];
    store.set({ loaded: true, visits: saved });
  })();
  return loading;
}

async function persist(visits: Visit[]) {
  store.set({ loaded: true, visits });
  try {
    await set(KEY, visits);
  } catch {
    // Kept in memory for this session.
  }
}

export async function saveVisit(visit: Visit): Promise<void> {
  await loadVisits();
  const visits = store.get().visits;
  const next = { ...visit, title: visit.board.title, updatedAt: Date.now() };
  const index = visits.findIndex((v) => v.id === visit.id);
  await persist(index === -1 ? [...visits, next] : visits.map((v, i) => (i === index ? next : v)));
}

/** Deleting the sample puts the original back. */
export async function deleteVisit(id: string): Promise<void> {
  await loadVisits();
  const visits = store.get().visits.filter((v) => v.id !== id);
  if (id === SAMPLE_ID) visits.unshift(sampleVisit());
  else await del(pdfKey(id)).catch(() => undefined);
  await persist(visits);
}

export async function savePdf(id: string, pdf: Blob): Promise<void> {
  try {
    await set(pdfKey(id), pdf);
  } catch {
    // Page links won't open after a reload; the board itself is saved.
  }
}

export async function getPdf(id: string): Promise<Blob | undefined> {
  if (id === SAMPLE_ID) {
    const response = await fetch(samplePdfUrl);
    return response.ok ? response.blob() : undefined;
  }
  return get<Blob>(pdfKey(id)).catch(() => undefined);
}

export function useVisits(): { loaded: boolean; visits: Visit[] } {
  return useStore(store);
}

export function useVisit(id: string): { loaded: boolean; visit: Visit | undefined } {
  const { loaded, visits } = useStore(store);
  return { loaded, visit: visits.find((v) => v.id === id) };
}

export { samplePdfUrl };
