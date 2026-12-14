import { describe, expect, it } from 'vitest';
import { crc16, pixComValor, pixRecebedor, pixValido } from './pix';

// QR estático real da instituição (chave CNPJ, sem valor).
const ORIGINAL = '00020126550014br.gov.bcb.pix0114652260880001000215Solicitacao Pix5204000053039865802BR5925FACULDADE DE ENSINO E INO6011LIMA CAMPOS62290525BsKTBZZLYaUs7hbGGidM5gENP63041551';

describe('pix', () => {
  it('confere o CRC do QR do banco', () => {
    expect(crc16(ORIGINAL.slice(0, -4))).toBe('1551');
    expect(pixValido(ORIGINAL)).toBe(true);
    expect(pixValido(ORIGINAL.replace('1551', '1552'))).toBe(false);
  });

  it('inclui o valor depois da moeda e antes do país, com CRC novo', () => {
    const c = pixComValor(ORIGINAL, 25.5);
    expect(c).toContain('5303986540525.505802BR');
    expect(pixValido(c)).toBe(true);
    expect(c).toContain('0114652260880001000');
  });

  it('troca um valor já existente e mantém o original quando não há valor', () => {
    const c = pixComValor(pixComValor(ORIGINAL, 10), 40);
    expect(c).toContain('540540.00');
    expect(c).not.toContain('540510.00');
    expect(pixComValor(ORIGINAL, 0)).toBe(ORIGINAL);
  });

  it('lê o recebedor', () => {
    expect(pixRecebedor(ORIGINAL)).toBe('FACULDADE DE ENSINO E INO');
  });
});
