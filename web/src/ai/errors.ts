// Plain-language descriptions of AI failures for the person, plus the raw detail for diagnostics.
export function errorDetail(error: unknown): string {
  if (error instanceof Error) {
    const code = (error as { code?: string }).code;
    return code ? `${code}: ${error.message}` : error.message;
  }
  return String(error);
}

export function plainReason(error: unknown): string {
  const detail = errorDetail(error).toLowerCase();
  if (typeof navigator !== 'undefined' && !navigator.onLine) return 'you are offline';
  if (detail.includes('only_on_device') || detail.includes('on-device model is not available'))
    return 'the on-device model isn’t available in this browser';
  if (detail.includes('localmodel') || detail.includes('languagemodel api not available'))
    return 'this browser has no on-device model';
  if (detail.includes('fetch') || detail.includes('network') || detail.includes('failed to fetch'))
    return 'the network request failed';
  if (detail.includes('app check') || detail.includes('appcheck')) return 'the app couldn’t prove it is genuine (App Check)';
  if (detail.includes('quota') || detail.includes('429') || detail.includes('resource_exhausted'))
    return 'the cloud model is busy right now';
  if (detail.includes('safety') || detail.includes('blocked')) return 'the model declined this request';
  return 'something went wrong with the AI request';
}
