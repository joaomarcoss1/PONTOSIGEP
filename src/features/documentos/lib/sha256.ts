export async function sha256Hex(dados: ArrayBuffer | Uint8Array): Promise<string> {
  // Cópia em buffer próprio: crypto.subtle exige BufferSource backed por ArrayBuffer.
  const bytes = new Uint8Array(dados instanceof Uint8Array ? dados : new Uint8Array(dados));
  const buf = await crypto.subtle.digest('SHA-256', bytes);
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}
