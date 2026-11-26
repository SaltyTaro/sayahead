// "AI on this device": whether Gemini Nano can draft here, and the button that downloads it.
import { Cloud, Cpu, DownloadSimple, Hourglass, WarningCircle } from '@phosphor-icons/react';
import { downloadDeviceModel, refreshDevice, useDevice } from '../ai/device';
import { Inset } from './parts';

export function DevicePanel() {
  const device = useDevice();
  switch (device.kind) {
    case 'checking':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={Hourglass} size="sm" />
            Checking this browser…
          </p>
        </div>
      );
    case 'available':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={Cpu} size="sm" />
            Gemini Nano is ready on this device
          </p>
          <p>Sentences are drafted here, even with no internet, and what you say stays on this computer.</p>
        </div>
      );
    case 'downloadable':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={DownloadSimple} size="sm" />
            Gemini Nano can run on this device
          </p>
          <p>
            Chrome downloads the model once (a few gigabytes). Until then, sentences are drafted by Gemini in the
            cloud.
          </p>
          <div className="actions">
            <button type="button" className="btn btn-ink" onClick={() => void downloadDeviceModel()}>
              Get the on-device model
            </button>
          </div>
        </div>
      );
    case 'downloading':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={DownloadSimple} size="sm" />
            Downloading Gemini Nano
          </p>
          <div
            className="progress"
            role="progressbar"
            aria-label="Download progress"
            aria-valuemin={0}
            aria-valuemax={100}
            aria-valuenow={Math.round(device.progress * 100)}
          >
            <span style={{ width: `${Math.round(device.progress * 100)}%` }} />
          </div>
          <p className="tabular">
            {Math.round(device.progress * 100)}% · you can keep using SayAhead; drafts use the cloud until it
            finishes.
          </p>
        </div>
      );
    case 'unavailable':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={Cloud} size="sm" />
            This device can’t run Gemini Nano
          </p>
          <p>
            It needs more memory or disk space than this computer has free. Sentences are drafted by Gemini in the
            cloud instead, and Stop, Wait and Speak as typed always work.
          </p>
        </div>
      );
    case 'no-api':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={Cloud} size="sm" />
            This browser has no on-device model
          </p>
          <p>
            Sentences are drafted by Gemini in the cloud. To draft on this device and offline, use desktop Chrome
            with its built-in AI turned on (chrome://flags, search “Prompt API”), then reload this page.
          </p>
          <div className="actions">
            <button type="button" className="btn" onClick={() => void refreshDevice()}>
              Check again
            </button>
          </div>
        </div>
      );
    case 'error':
      return (
        <div className="device-panel">
          <p className="device-head">
            <Inset icon={WarningCircle} size="sm" />
            The on-device model didn’t start
          </p>
          <p>Drafts use the cloud for now. Details: {device.detail}</p>
          <div className="actions">
            <button type="button" className="btn" onClick={() => void refreshDevice()}>
              Check again
            </button>
          </div>
        </div>
      );
  }
}
