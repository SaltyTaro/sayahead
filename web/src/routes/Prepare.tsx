// Prepare: pick the clinic's handout and build the board with Gemini in the cloud.
import { useEffect, useRef, useState, type DragEvent } from 'react';
import { Cloud, FilePdf, UploadSimple, WarningCircle } from '@phosphor-icons/react';
import { BoardError, buildBoard, countPdfPages, MAX_PDF_BYTES } from '../ai/board';
import { plainReason } from '../ai/errors';
import { samplePdfUrl, savePdf, saveVisit, type Visit } from '../data/visits';
import { fileSize, newId, seconds } from '../lib/format';
import { useOnline } from '../net';
import { navigate } from '../router';
import { Inset, TopBar } from '../ui/parts';

interface Picked {
  name: string;
  blob: Blob;
  pages?: number;
}

export function Prepare() {
  const [picked, setPicked] = useState<Picked | null>(null);
  const [over, setOver] = useState(false);
  const [building, setBuilding] = useState(false);
  const [elapsed, setElapsed] = useState(0);
  const [error, setError] = useState('');
  const input = useRef<HTMLInputElement>(null);
  const online = useOnline();

  useEffect(() => {
    if (!building) return;
    const start = performance.now();
    const timer = setInterval(() => setElapsed(performance.now() - start), 100);
    return () => clearInterval(timer);
  }, [building]);

  const accept = async (file: File | Blob, name: string) => {
    setError('');
    if (file.type && file.type !== 'application/pdf') {
      setError('That file isn’t a PDF. Choose the clinic’s handout as a PDF.');
      return;
    }
    if (file.size > MAX_PDF_BYTES) {
      setError(`That PDF is ${fileSize(file.size)}. The limit is 15 MB.`);
      return;
    }
    const pages = countPdfPages(new Uint8Array(await file.arrayBuffer()));
    setPicked({ name, blob: file, pages });
  };

  const useSample = async () => {
    const response = await fetch(samplePdfUrl);
    await accept(await response.blob(), 'clinic-handout.pdf');
  };

  const onDrop = (event: DragEvent) => {
    event.preventDefault();
    setOver(false);
    const file = event.dataTransfer.files[0];
    if (file) void accept(file, file.name);
  };

  const build = async () => {
    if (!picked) return;
    setBuilding(true);
    setError('');
    try {
      const built = await buildBoard(picked.blob);
      const now = Date.now();
      const visit: Visit = {
        id: newId(),
        title: built.board.title,
        board: built.board,
        origin: 'pdf',
        createdAt: now,
        updatedAt: now,
        pdfName: picked.name,
        pdfBytes: picked.blob.size,
        pdfPages: picked.pages,
        build: { millis: built.millis, model: built.model },
      };
      await savePdf(visit.id, picked.blob);
      await saveVisit(visit);
      navigate(`/visit/${visit.id}/review`);
    } catch (e) {
      setError(e instanceof BoardError ? e.message : `The board couldn’t be built: ${plainReason(e)}. Your PDF is still here; try again.`);
      setBuilding(false);
    }
  };

  return (
    <>
      <TopBar back={{ to: '/', label: 'Visits' }} title="Prepare a visit" />
      <main id="main" tabIndex={-1} className="page page-narrow">
        <section className="intro">
          <h1>Prepare a visit</h1>
          <p className="lede">
            Choose the handout your clinic sent you. Gemini reads it in the cloud and makes a board of the words and
            questions this visit is likely to need. You can check and change everything before the visit.
          </p>
        </section>

        {building && picked ? (
          <section className="building on-dark" aria-live="polite">
            <Inset icon={Cloud} size="lg" tone="sign" />
            <div>
              <p className="building-title">Reading {picked.name} in the cloud</p>
              <p className="muted" style={{ color: 'var(--on-frame-muted)' }}>
                This happens only now, before the visit. It usually takes 5 to 20 seconds.
              </p>
            </div>
            <p className="elapsed" aria-hidden="true">
              {seconds(elapsed)}
            </p>
          </section>
        ) : (
          <section className="section" aria-labelledby="pick-h">
            <h2 id="pick-h">
              <Inset icon={FilePdf} size="sm" />
              The clinic’s handout
            </h2>
            {picked ? (
              <div className="picked">
                <Inset icon={FilePdf} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <p className="picked-name">{picked.name}</p>
                  <p className="muted">
                    {fileSize(picked.blob.size)}
                    {picked.pages ? ` · ${picked.pages} pages` : ''}
                  </p>
                </div>
                <button type="button" className="btn btn-quiet" onClick={() => setPicked(null)}>
                  Choose another
                </button>
              </div>
            ) : (
              <div
                className="dropzone"
                data-over={over}
                onDragOver={(e) => {
                  e.preventDefault();
                  setOver(true);
                }}
                onDragLeave={() => setOver(false)}
                onDrop={onDrop}
              >
                <Inset icon={UploadSimple} size="lg" />
                <p>Drop the PDF here, or</p>
                <button type="button" className="btn btn-ink" onClick={() => input.current?.click()}>
                  Choose a PDF
                </button>
                <input
                  ref={input}
                  type="file"
                  accept="application/pdf"
                  className="sr-only"
                  tabIndex={-1}
                  aria-hidden="true"
                  onChange={(e) => {
                    const file = e.target.files?.[0];
                    if (file) void accept(file, file.name);
                    e.target.value = '';
                  }}
                />
                <button type="button" className="btn btn-quiet" onClick={() => void useSample()}>
                  Or use the sample handout (a fictional dental clinic, 4 pages)
                </button>
              </div>
            )}
            <p className="section-note">
              Use the clinic’s general handout, not your medical record. The board leaves out names, dates of birth,
              phone numbers and ID numbers even if the handout has them.
            </p>
            {error && (
              <div className="notice notice-error" role="alert">
                <Inset icon={WarningCircle} size="sm" />
                <p>{error}</p>
              </div>
            )}
            <div className="actions">
              <button type="button" className="btn btn-sign btn-lg" disabled={!picked || !online} onClick={() => void build()}>
                <Cloud weight="fill" aria-hidden="true" />
                Build my board
              </button>
            </div>
            {!online && <p className="muted">Building a board needs the internet, because the handout is read in the cloud.</p>}
          </section>
        )}
      </main>
    </>
  );
}
