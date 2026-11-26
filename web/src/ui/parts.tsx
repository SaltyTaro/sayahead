// Shared UI parts: pictogram insets, the brand mark, the top bar, the AI status, and tiles.
import type { ReactNode } from 'react';
import { ArrowLeft, Check, Cloud, Cpu, DownloadSimple, Hourglass, WifiSlash, type Icon } from '@phosphor-icons/react';
import { useDevice } from '../ai/device';
import { useOnline } from '../net';
import { Link } from '../router';

export function Inset({ icon: Glyph, size, tone }: { icon: Icon; size?: 'xs' | 'sm' | 'lg'; tone?: 'sign' }) {
  const className = ['inset', size && `inset-${size}`, tone === 'sign' && 'inset-sign'].filter(Boolean).join(' ');
  return (
    <span className={className} aria-hidden="true">
      <Glyph weight="fill" />
    </span>
  );
}

/** The SayAhead mark: a speech bubble with an arrow pointing ahead, on sign yellow. */
export function Mark({ size = 30 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 64 64" aria-hidden="true" focusable="false">
      <rect width="64" height="64" rx="3" fill="#FFCC00" />
      <path d="M10 12h44v30H30L19 53V42h-9z" fill="#111111" />
      <path d="M21 27h21M35 20l7 7-7 7" fill="none" stroke="#FFCC00" strokeWidth="5" strokeLinecap="butt" strokeLinejoin="miter" />
    </svg>
  );
}

export function TopBar({ back, title, children }: { back?: { to: string; label: string }; title?: string; children?: ReactNode }) {
  return (
    <header className="topbar on-dark">
      {back ? (
        <Link className="topbar-back" to={back.to}>
          <ArrowLeft weight="bold" aria-hidden="true" />
          {back.label}
        </Link>
      ) : (
        <Link className="wordmark" to="/">
          <Mark />
          SayAhead
        </Link>
      )}
      {title && <span className="topbar-title">{title}</span>}
      <div className="topbar-end">{children}</div>
    </header>
  );
}

/** Where AI runs right now, in plain words. */
export function AiStatus() {
  const device = useDevice();
  const online = useOnline();
  let icon: Icon = Cloud;
  let text: string;
  if (device.kind === 'checking') {
    icon = Hourglass;
    text = 'Checking AI…';
  } else if (device.kind === 'available') {
    icon = Cpu;
    text = online ? 'On-device AI ready' : 'Offline · on-device AI ready';
  } else if (!online) {
    icon = WifiSlash;
    text = 'Offline · tiles and typing only';
  } else if (device.kind === 'downloading') {
    icon = DownloadSimple;
    text = `Getting on-device AI ${Math.round(device.progress * 100)}%`;
  } else {
    text = 'Cloud AI';
  }
  return (
    <span className="status" role="status">
      <Inset icon={icon} size="xs" />
      <span className="narrow-hide">{text}</span>
      <span className="sr-only narrow-only">{text}</span>
    </span>
  );
}

export function Tile({
  label,
  pressed,
  onToggle,
  className,
  icon,
}: {
  label: string;
  pressed: boolean;
  onToggle: () => void;
  className?: string;
  icon?: ReactNode;
}) {
  return (
    <button type="button" className={`tile${className ? ` ${className}` : ''}`} aria-pressed={pressed} onClick={onToggle}>
      {icon}
      <span>{label}</span>
      <Check className="tick" weight="bold" aria-hidden="true" />
    </button>
  );
}
