// Text-to-speech with the browser's own voices (speechSynthesis). It is the system voice, not a
// model API. Voices that run on this device (localService) are preferred so speech works offline.
import { settings } from './data/settings';
import { createStore, useStore } from './lib/store';

const voices = createStore<SpeechSynthesisVoice[]>([]);
const speaking = createStore<boolean>(false);

export const speechSupported = typeof window !== 'undefined' && 'speechSynthesis' in window;

if (speechSupported) {
  const load = () => voices.set(speechSynthesis.getVoices().filter((v) => v.lang.toLowerCase().startsWith('en')));
  load();
  speechSynthesis.addEventListener('voiceschanged', load);
}

/** The saved voice, else the first English voice that runs on this device, else any English voice. */
export function chooseVoice(list: SpeechSynthesisVoice[], preferredURI?: string): SpeechSynthesisVoice | undefined {
  return (
    list.find((v) => v.voiceURI === preferredURI) ??
    list.find((v) => v.localService && v.default) ??
    list.find((v) => v.localService) ??
    list[0]
  );
}

export function speak(text: string): Promise<void> {
  if (!speechSupported || !text.trim()) return Promise.resolve();
  speechSynthesis.cancel();
  const utterance = new SpeechSynthesisUtterance(text);
  const { voiceURI, rate } = settings();
  const voice = chooseVoice(voices.get(), voiceURI);
  if (voice) utterance.voice = voice;
  utterance.lang = voice?.lang ?? 'en-US';
  utterance.rate = rate;
  return new Promise((resolve) => {
    const done = () => {
      speaking.set(false);
      resolve();
    };
    utterance.onend = done;
    utterance.onerror = done;
    speaking.set(true);
    speechSynthesis.speak(utterance);
  });
}

export function stopSpeaking() {
  if (speechSupported) speechSynthesis.cancel();
  speaking.set(false);
}

export function useVoices(): SpeechSynthesisVoice[] {
  return useStore(voices);
}

export function useSpeaking(): boolean {
  return useStore(speaking);
}
