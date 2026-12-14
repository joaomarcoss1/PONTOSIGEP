/**
 * "Pix copia e cola" (BR Code / EMV-MPM) a partir do QR estático da instituição.
 * O QR do banco não traz valor; aqui o campo 54 (valor da transação) é incluído para que
 * o aluno pague exatamente o preço do evento, e o CRC16 do fim do código é recalculado.
 */

interface Campo { id: string; valor: string }

function lerCampos(payload: string): Campo[] {
  const campos: Campo[] = [];
  let i = 0;
  while (i < payload.length) {
    const id = payload.slice(i, i + 2);
    const tam = Number(payload.slice(i + 2, i + 4));
    if (!/^\d{2}$/.test(id) || !Number.isInteger(tam) || i + 4 + tam > payload.length) throw new Error('Código Pix inválido');
    campos.push({ id, valor: payload.slice(i + 4, i + 4 + tam) });
    i += 4 + tam;
  }
  return campos;
}

const campo = (id: string, valor: string) => `${id}${String(valor.length).padStart(2, '0')}${valor}`;

/** CRC16-CCITT (polinômio 0x1021, valor inicial 0xFFFF), como exige o padrão do Banco Central. */
export function crc16(texto: string): string {
  let crc = 0xffff;
  for (const byte of new TextEncoder().encode(texto)) {
    crc ^= byte << 8;
    for (let b = 0; b < 8; b++) crc = crc & 0x8000 ? ((crc << 1) ^ 0x1021) & 0xffff : (crc << 1) & 0xffff;
  }
  return crc.toString(16).toUpperCase().padStart(4, '0');
}

export function pixValido(payload: string): boolean {
  try {
    const p = payload.trim();
    if (!p.startsWith('000201') || !/6304[0-9A-F]{4}$/i.test(p)) return false;
    lerCampos(p);
    return crc16(p.slice(0, -4)) === p.slice(-4).toUpperCase();
  } catch {
    return false;
  }
}

/** Devolve o código com o valor informado (ou o original, se valor for 0/vazio). */
export function pixComValor(payload: string, valor: number | null | undefined): string {
  const campos = lerCampos(payload.trim()).filter((c) => c.id !== '63' && c.id !== '54');
  if (valor && valor > 0) {
    const pos = campos.findIndex((c) => Number(c.id) > 54);
    campos.splice(pos === -1 ? campos.length : pos, 0, { id: '54', valor: valor.toFixed(2) });
  }
  const semCrc = campos.map((c) => campo(c.id, c.valor)).join('') + '6304';
  return semCrc + crc16(semCrc);
}

/** Nome do recebedor (campo 59), para conferência na tela. */
export function pixRecebedor(payload: string): string | null {
  try {
    return lerCampos(payload.trim()).find((c) => c.id === '59')?.valor ?? null;
  } catch {
    return null;
  }
}
