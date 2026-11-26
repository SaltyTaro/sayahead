import { addLog } from '../data/log';
import { resources } from '../resources';
import { speak, stopSpeaking } from '../speech';

/** Stop and Wait: spoken at once with no model, and logged. Returns what was said. */
export function sayImmediate(visitId: string, id: 'stop' | 'wait'): string {
  const tile = resources.tiles.immediate.find((t) => t.id === id);
  const text = tile?.say ?? (id === 'stop' ? 'Please stop.' : 'Please wait.');
  stopSpeaking();
  void speak(text);
  void addLog(visitId, { text, how: 'immediate' });
  return text;
}
