// The visit log -> a recap, on this device only. If there is no on-device model, the app shows
// the plain log instead: what someone said in a clinic never goes to the cloud.
import type { LogEntry } from '../data/log';
import { clockTime } from '../lib/format';
import { resources } from '../resources';
import { recapModel } from './models';

export interface Recap {
  asked: string[];
  declined: string[];
  followUps: string[];
  millis: number;
}

export function recapPrompt(entries: LogEntry[]): string {
  const lines = entries.map((e) => `- ${clockTime(e.at)} ${e.text}`).join('\n');
  return `${resources.recapInstructions.trim()}\n\nReply with JSON: {"asked": [], "declined": [], "followUps": []}.\n\nWhat they said:\n${lines}`;
}

export async function makeRecap(entries: LogEntry[]): Promise<Recap> {
  const start = performance.now();
  const result = await recapModel().generateContent(recapPrompt(entries));
  if (result.response.inferenceSource !== 'on_device') {
    // Defensive: ONLY_ON_DEVICE never calls the cloud, and this would be a bug worth seeing.
    throw new Error('Recap ran somewhere other than this device.');
  }
  const millis = Math.round(performance.now() - start);
  const text = result.response.text().trim().replace(/^```(?:json)?\s*|\s*```$/g, '');
  const parsed = JSON.parse(text) as Partial<Recap>;
  const list = (v: unknown) => (Array.isArray(v) ? v.filter((s): s is string => typeof s === 'string' && s.trim() !== '') : []);
  return { asked: list(parsed.asked), declined: list(parsed.declined), followUps: list(parsed.followUps), millis };
}
