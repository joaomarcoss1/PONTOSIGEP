import { describe, expect, it } from 'vitest';
import { createHmac } from 'node:crypto';
import { codigoQrPessoal, hmacCurto, janelaAtual, lerUrlPresenca, segundosRestantes } from './qrDinamico';

const SEG = 'a1b2c3d4e5f60718293a4b5c6d7e8f9012345678';
const ALUNO = '00000000-0000-0000-0000-0000000000e1';

describe('QR dinâmico', () => {
  it('bate com o HMAC calculado no servidor (pgcrypto hmac sha256, hex)', async () => {
    const msg = `${ALUNO}.1234`;
    const esperado = createHmac('sha256', Buffer.from(SEG, 'hex')).update(msg).digest('hex').slice(0, 12);
    expect(await hmacCurto(msg, SEG, 12)).toBe(esperado);
  });
  it('monta o código no formato IPDC1 com a janela de 30 s', async () => {
    const agora = 1_800_000_000_000;
    const c = await codigoQrPessoal(ALUNO, SEG, agora);
    const [pre, id, j, sig] = c.split('.');
    expect(pre).toBe('IPDC1');
    expect(id).toBe(ALUNO);
    expect(Number(j)).toBe(janelaAtual(agora));
    expect(sig).toMatch(/^[0-9a-f]{12}$/);
    expect(await codigoQrPessoal(ALUNO, SEG, agora + 29_000 - (agora % 30_000))).toBe(c);
  });
  it('conta os segundos até o próximo código', () => {
    expect(segundosRestantes(30_000 * 10)).toBe(30);
    expect(segundosRestantes(30_000 * 10 + 29_500)).toBe(1);
  });
  it('lê a URL do QR do telão e ignora o resto', () => {
    expect(lerUrlPresenca('https://x.app/conecta/eventos/afb91bec-fdd1-4782-a545-52c91f61099d/presenca?c=0a1b2c3d4e'))
      .toEqual({ eventoId: 'afb91bec-fdd1-4782-a545-52c91f61099d', codigo: '0a1b2c3d4e' });
    expect(lerUrlPresenca('https://evil.com/?c=1')).toBeNull();
  });
});
