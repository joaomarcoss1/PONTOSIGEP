/**
 * QR pessoal dinâmico do aluno: "IPDC1.<aluno_id>.<janela>.<hmac12>", janela de 30 s.
 * Mesmo cálculo de public._hmac_curto no banco: HMAC-SHA256(chave = segredo em hex, msg = "<aluno_id>.<janela>"),
 * primeiros 12 dígitos hex. Funciona sem internet depois que a credencial foi carregada.
 */
export const JANELA_MS = 30_000;
export const janelaAtual = (agora = Date.now()) => Math.floor(agora / JANELA_MS);

function hexParaBytes(hex: string): Uint8Array<ArrayBuffer> {
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  return out;
}

export async function hmacCurto(mensagem: string, segredoHex: string, tamanho: number): Promise<string> {
  const chave = await crypto.subtle.importKey('raw', hexParaBytes(segredoHex), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const sig = new Uint8Array(await crypto.subtle.sign('HMAC', chave, new TextEncoder().encode(mensagem)));
  return Array.from(sig).map((b) => b.toString(16).padStart(2, '0')).join('').slice(0, tamanho);
}

export async function codigoQrPessoal(alunoId: string, segredoHex: string, agora = Date.now()): Promise<string> {
  const j = janelaAtual(agora);
  return `IPDC1.${alunoId}.${j}.${await hmacCurto(`${alunoId}.${j}`, segredoHex, 12)}`;
}

/** Segundos até o próximo código. */
export const segundosRestantes = (agora = Date.now()) => Math.ceil((JANELA_MS - (agora % JANELA_MS)) / 1000);

/** Extrai o código do QR do telão a partir da URL lida pela câmera: /conecta/eventos/<id>/presenca?c=<codigo>. */
export function lerUrlPresenca(texto: string): { eventoId: string; codigo: string } | null {
  const m = /\/conecta\/eventos\/([0-9a-f-]{36})\/presenca\?(?:.*&)?c=([0-9a-f]{10})/i.exec(texto);
  return m ? { eventoId: m[1], codigo: m[2].toLowerCase() } : null;
}
