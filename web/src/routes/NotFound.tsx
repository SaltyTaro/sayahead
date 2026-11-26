import { Link } from '../router';
import { TopBar } from '../ui/parts';

export function NotFound() {
  return (
    <>
      <TopBar />
      <main id="main" tabIndex={-1} className="page page-narrow">
        <div className="intro">
          <h1>This page isn’t here</h1>
          <p className="lede">The visit may have been deleted on this device, or the link is wrong.</p>
          <div className="actions">
            <Link className="btn btn-ink btn-lg" to="/">
              Go to your visits
            </Link>
          </div>
        </div>
      </main>
    </>
  );
}
