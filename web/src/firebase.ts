// Firebase app, App Check and the AI Logic entry point.
// App Check: reCAPTCHA Enterprise on the hosted site; on localhost the debug provider with a token
// registered in the console (web/.env.development.local, never shipped in production builds).
import { initializeApp, type FirebaseApp } from 'firebase/app';
import { initializeAppCheck, ReCaptchaEnterpriseProvider } from 'firebase/app-check';
import { getAI, GoogleAIBackend, type AI } from 'firebase/ai';

const env = import.meta.env;

const config = {
  apiKey: env.VITE_FB_API_KEY as string | undefined,
  authDomain: env.VITE_FB_AUTH_DOMAIN as string | undefined,
  projectId: env.VITE_FB_PROJECT_ID as string | undefined,
  storageBucket: env.VITE_FB_STORAGE_BUCKET as string | undefined,
  messagingSenderId: env.VITE_FB_MESSAGING_SENDER_ID as string | undefined,
  appId: env.VITE_FB_APP_ID as string | undefined,
};

export const firebaseConfigured = Boolean(config.apiKey && config.appId && config.projectId);

let app: FirebaseApp | undefined;
let ai: AI | undefined;
let appCheckState: 'off' | 'debug' | 'recaptcha-enterprise' = 'off';

declare global {
  // Read by the App Check debug provider.
  var FIREBASE_APPCHECK_DEBUG_TOKEN: string | boolean | undefined;
}

export function firebaseApp(): FirebaseApp {
  if (!firebaseConfigured) throw new Error('Firebase is not configured: add web/.env.local (see README).');
  if (!app) {
    app = initializeApp(config);
    startAppCheck(app);
  }
  return app;
}

function startAppCheck(instance: FirebaseApp) {
  if (typeof document === 'undefined') return; // Node (live tests): no App Check.
  const siteKey = env.VITE_RECAPTCHA_ENTERPRISE_SITE_KEY as string | undefined;
  if (!siteKey) return;
  if (import.meta.env.DEV) {
    const token = env.VITE_APPCHECK_DEBUG_TOKEN as string | undefined;
    globalThis.FIREBASE_APPCHECK_DEBUG_TOKEN = token || true;
    appCheckState = 'debug';
  } else {
    appCheckState = 'recaptcha-enterprise';
  }
  initializeAppCheck(instance, {
    provider: new ReCaptchaEnterpriseProvider(siteKey),
    isTokenAutoRefreshEnabled: true,
  });
}

export function getAi(): AI {
  if (!ai) ai = getAI(firebaseApp(), { backend: new GoogleAIBackend() });
  return ai;
}

/** Starts Firebase first, so a page that hasn't called the AI yet still reports the real mode. */
export function appCheckMode() {
  if (firebaseConfigured) firebaseApp();
  return appCheckState;
}
