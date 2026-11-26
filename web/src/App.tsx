import { useEffect, useRef } from 'react';
import { refreshDevice } from './ai/device';
import { loadVisits, SAMPLE_ID, useVisits } from './data/visits';
import { match, usePath } from './router';
import { Benchmark } from './routes/Benchmark';
import { Diagnostics } from './routes/Diagnostics';
import { Home } from './routes/Home';
import { LogPage } from './routes/LogPage';
import { NotFound } from './routes/NotFound';
import { Prepare } from './routes/Prepare';
import { Review } from './routes/Review';
import { Room } from './routes/Room';

function useRoute(path: string): { screen: React.ReactNode; title: string } {
  const { visits } = useVisits();
  const titleOf = (id: string) => visits.find((v) => v.id === id)?.title ?? 'Visit';
  let params: Record<string, string> | null;
  if (path === '/') return { screen: <Home />, title: '' };
  if (path === '/prepare') return { screen: <Prepare />, title: 'Prepare a visit' };
  if (path === '/diagnostics') return { screen: <Diagnostics />, title: 'Diagnostics' };
  if (path === '/benchmark') return { screen: <Benchmark />, title: 'Benchmark' };
  if ((params = match('/benchmark/:id', path)))
    return { screen: <Room visitId={SAMPLE_ID} benchId={params.id} />, title: `Benchmark ${params.id.replace(/^m0?/, 'message ')}` };
  if ((params = match('/visit/:id/room', path))) return { screen: <Room visitId={params.id} />, title: titleOf(params.id) };
  if ((params = match('/visit/:id/review', path)))
    return { screen: <Review visitId={params.id} />, title: `Review: ${titleOf(params.id)}` };
  if ((params = match('/visit/:id/log', path))) return { screen: <LogPage visitId={params.id} />, title: `What I said: ${titleOf(params.id)}` };
  return { screen: <NotFound />, title: 'Not found' };
}

export function App() {
  const path = usePath();
  const { screen, title } = useRoute(path);
  const first = useRef(true);

  useEffect(() => {
    void loadVisits();
    void refreshDevice();
  }, []);

  useEffect(() => {
    document.title = title ? `${title} · SayAhead` : 'SayAhead';
  }, [title]);

  // Move focus to the new page so screen readers announce it; not on the first load.
  useEffect(() => {
    if (first.current) {
      first.current = false;
      return;
    }
    document.getElementById('main')?.focus({ preventScroll: true });
  }, [path]);

  return (
    <>
      <a className="skip-link" href="#main">
        Skip to content
      </a>
      {screen}
    </>
  );
}
