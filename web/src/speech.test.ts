import { describe, expect, it } from 'vitest';
import { chooseVoice, rankVoices, voiceQuality } from './speech';

const v = (name: string, lang: string, localService: boolean) => ({ name, lang, localService, voiceURI: name, default: false });

// The English voices desktop Chrome on Windows offers.
const windows = [
  v('Microsoft David - English (United States)', 'en-US', true),
  v('Microsoft Zira - English (United States)', 'en-US', true),
  v('Google US English', 'en-US', false),
  v('Google UK English Female', 'en-GB', false),
];

describe('voices', () => {
  it('rates neural and premium voices above the rest', () => {
    expect(voiceQuality({ name: 'Microsoft Aria Online (Natural) - English (United States)' })).toBe(3);
    expect(voiceQuality({ name: 'Ava (Premium)' })).toBe(3);
    expect(voiceQuality({ name: 'Samantha (Enhanced)' })).toBe(2);
    expect(voiceQuality({ name: 'Microsoft David - English (United States)' })).toBe(1);
    expect(voiceQuality({ name: 'eSpeak English' })).toBe(0);
  });

  it('defaults to a voice on this device, even when an online voice sounds better', () => {
    expect(chooseVoice(windows, undefined, true, 'en-US')?.localService).toBe(true);
  });

  it('picks the most natural voice on this device', () => {
    const mac = [v('Fred', 'en-US', true), v('Samantha (Enhanced)', 'en-US', true), v('Daniel', 'en-GB', true)];
    expect(chooseVoice(mac, undefined, true, 'en-US')?.name).toBe('Samantha (Enhanced)');
  });

  it('uses a saved online voice only while online', () => {
    expect(chooseVoice(windows, 'Google US English', true)?.name).toBe('Google US English');
    expect(chooseVoice(windows, 'Google US English', false)?.localService).toBe(true);
  });

  it('prefers the region of the person among equally natural voices', () => {
    const ranked = rankVoices([v('Daniel', 'en-GB', true), v('Rishi', 'en-IN', true), v('Alex', 'en-US', true)], 'en-IN');
    expect(ranked[0].name).toBe('Rishi');
  });
});
