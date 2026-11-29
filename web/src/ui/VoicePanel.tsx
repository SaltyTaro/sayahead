// The voice SayAhead speaks with. Voices on this device work offline and keep the words on the
// device. Online voices sound more natural on some computers, but need internet and send the words
// to the voice service, so they are only used when the person picks one.
import { SpeakerHigh } from '@phosphor-icons/react';
import { updateSettings, useSettings } from '../data/settings';
import { useOnline } from '../net';
import { chooseVoice, rankVoices, SAMPLE_SENTENCE, speak, speechSupported, useVoices, voiceQuality } from '../speech';

const speed = (rate: number) => rate.toFixed(2).replace(/0$/, '');

export function VoicePanel() {
  const list = useVoices();
  const { voiceURI, rate } = useSettings();
  const online = useOnline();

  if (!speechSupported) {
    return <p className="muted">This browser can’t speak aloud. Show on screen still works.</p>;
  }
  if (list.length === 0) {
    return <p className="muted">Loading the voices on this computer…</p>;
  }

  const ranked = rankVoices(list);
  const local = ranked.filter((v) => v.localService);
  const remote = ranked.filter((v) => !v.localService);
  const bestLocal = local[0];
  const saved = list.some((v) => v.voiceURI === voiceURI) ? voiceURI : undefined;
  const now = chooseVoice(list, saved, online);
  const mechanical = (bestLocal ? voiceQuality(bestLocal) : 0) <= 1;

  const pick = (uri: string) => {
    updateSettings({ voiceURI: uri || undefined });
    void speak(SAMPLE_SENTENCE, uri || undefined);
  };

  return (
    <div className="voice-panel">
      <div className="field">
        <label className="field-label" htmlFor="voice">
          Voice
        </label>
        <select id="voice" className="select" value={saved ?? ''} onChange={(e) => pick(e.target.value)}>
          <option value="">Most natural on this device{bestLocal ? ` (${bestLocal.name})` : ''}</option>
          {local.length > 0 && (
            <optgroup label="On this device, works offline">
              {local.map((v) => (
                <option key={v.voiceURI} value={v.voiceURI}>
                  {v.name}
                </option>
              ))}
            </optgroup>
          )}
          {remote.length > 0 && (
            <optgroup label="Online: needs internet, and your words go to the voice service">
              {remote.map((v) => (
                <option key={v.voiceURI} value={v.voiceURI}>
                  {v.name}
                </option>
              ))}
            </optgroup>
          )}
        </select>
      </div>
      <div className="field">
        <label className="field-label" htmlFor="rate">
          Speed
        </label>
        <div className="range-row">
          <input
            id="rate"
            type="range"
            className="range"
            min={0.7}
            max={1.3}
            step={0.05}
            value={rate}
            aria-valuetext={`${speed(rate)} times normal speed`}
            onChange={(e) => updateSettings({ rate: Number(e.target.value) })}
          />
          <output htmlFor="rate" className="tabular" aria-hidden="true">
            {speed(rate)}×
          </output>
        </div>
      </div>
      <div className="actions">
        <button type="button" className="btn" onClick={() => void speak(SAMPLE_SENTENCE)}>
          <SpeakerHigh weight="fill" aria-hidden="true" />
          Try it
        </button>
      </div>
      {now && (
        <p className="section-note">
          Speaking with <b>{now.name}</b>
          {now.localService ? ', on this device. It works offline.' : ', online. It needs internet.'}
          {saved && !online && list.find((v) => v.voiceURI === saved)?.localService === false
            ? ' You are offline, so SayAhead uses a voice on this device until you are back online.'
            : ''}
        </p>
      )}
      {mechanical && (
        <p className="section-note">
          The voices built into this computer can sound mechanical. You can install a more natural one in your
          computer’s speech settings
          {remote.length > 0 ? ', or pick an online voice above if you are happy for your words to go to the voice service' : ''}.
        </p>
      )}
    </div>
  );
}
