import { describe, expect, it } from 'vitest';
import { CODE_ALPHABET, formatCode, isValidCode, makeCode, normalizeCode } from './share';

describe('share codes', () => {
  it('makes valid 6-character codes from the unambiguous alphabet', () => {
    for (let i = 0; i < 200; i++) {
      const code = makeCode();
      expect(isValidCode(code)).toBe(true);
    }
  });

  it('never uses look-alike characters', () => {
    for (const c of '0O1IL2Z5S8B') expect(CODE_ALPHABET.includes(c)).toBe(false);
  });

  it('rejects bytes that would bias the alphabet', () => {
    // 250..255 are skipped; the rest map with modulo.
    let calls = 0;
    const code = makeCode((n) => {
      calls++;
      return calls === 1 ? new Uint8Array(n).fill(255) : new Uint8Array(n).fill(0);
    });
    expect(code).toBe('AAAAAA');
  });

  it('normalizes typed input and formats for display', () => {
    expect(normalizeCode(' k7p-3qx ')).toBe('K7P3QX');
    expect(isValidCode('K7P3QX')).toBe(true);
    expect(isValidCode('K7P3Q')).toBe(false);
    expect(isValidCode('K0P3QX')).toBe(false);
    expect(formatCode('K7P3QX')).toBe('K7P 3QX');
  });
});
