// Text-to-speech with the browser's own voices (speechSynthesis). It is the system voice, not a
// model API. The default is the most natural voice that runs on this device, so speech works
// offline and the words stay on the device. Online voices (localService false) are used only when
// the person picks one, and only while online.
import { settings } from './data/settings';
import { createStore, useStore } from './lib/store';

const voices = createStore<SpeechSynthesisVoice[]>([]);
const speaking = createStore<boolean>(false);

export const speechSupported = typeof window !== 'undefined' && 'speechSynthesis' in window;

export const SAMPLE_SENTENCE = 'Hello. Please give me a moment to answer.';

if (speechSupported) {
  const load = () => voices.set(speechSynthesis.getVoices().filter((v) => v.lang.toLowerCase().startsWith('en')));
  load();
  speechSynthesis.addEventListener('voiceschanged', load);
}

type VoiceLike = Pick<SpeechSynthesisVoice, 'name' | 'lang' | 'localService' | 'voiceURI' | 'default'>;

/**
 * How natural a voice sounds, guessed from its name (browsers don't report quality):
 * 3 neural or premium voices, 2 enhanced voices and Google's voices, 1 the rest, 0 eSpeak.
 */
export function voiceQuality(voice: Pick<VoiceLike, 'name'>): number {
  const name = voice.name.toLowerCase();
  if (name.includes('espeak')) return 0;
  if (/natural|neural|premium|wavenet|studio|journey/.test(name)) return 3;
  if (name.includes('enhanced') || name.startsWith('google')) return 2;
  return 1;
}

const defaultLang = () => (typeof navigator === 'undefined' ? 'en-US' : navigator.language);
const norm = (lang: string) => lang.toLowerCase().replace('_', '-');

/** Most natural first; then voices for the person's own region; then by name. */
export function rankVoices<V extends VoiceLike>(list: V[], lang = defaultLang()): V[] {
  const region = norm(lang);
  const mine = (v: V) => (norm(v.lang) === region ? 1 : 0);
  return [...list].sort((a, b) => voiceQuality(b) - voiceQuality(a) || mine(b) - mine(a) || a.name.localeCompare(b.name));
}

/**
 * The saved voice (an online voice only while online), else the most natural voice that runs on
 * this device, else any English voice.
 */
export function chooseVoice<V extends VoiceLike>(list: V[], preferredURI?: string, online = true, lang?: string): V | undefined {
  const saved = list.find((v) => v.voiceURI === preferredURI);
  if (saved && (saved.localService || online)) return saved;
  const ranked = rankVoices(list, lang);
  return ranked.find((v) => v.localService) ?? ranked[0];
}

const isOnline = () => typeof navigator === 'undefined' || navigator.onLine !== false;

export function speak(text: string, voiceURI = settings().voiceURI): Promise<void> {
  if (!speechSupported || !text.trim()) return Promise.resolve();
  speechSynthesis.cancel();
  const list = voices.get();
  const voice = chooseVoice(list, voiceURI, isOnline());
  return new Promise((resolve) => {
    const done = () => {
      speaking.set(false);
      resolve();
    };
    const say = (v: SpeechSynthesisVoice | undefined, retry: boolean) => {
      const utterance = new SpeechSynthesisUtterance(text);
      if (v) utterance.voice = v;
      utterance.lang = v?.lang ?? 'en-US';
      utterance.rate = settings().rate;
      utterance.onend = done;
      utterance.onerror = (event) => {
        // An online voice that fails (the network dropped) falls back to a voice on this device.
        const local = chooseVoice(list.filter((x) => x.localService));
        if (retry && v && !v.localService && local && event.error !== 'interrupted' && event.error !== 'canceled') say(local, false);
        else done();
      };
      speaking.set(true);
      speechSynthesis.speak(utterance);
    };
    say(voice, true);
  });
}

/** The voice speech will use now. */
export function currentVoice(): SpeechSynthesisVoice | undefined {
  return chooseVoice(voices.get(), settings().voiceURI, isOnline());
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
