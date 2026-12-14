import { describe, expect, it } from 'vitest';
import { preencherModelo, renderDocumentoPdf, type SnapshotDocumento } from './renderPdf';

const base: SnapshotDocumento = {
  modelo: 'certificado_evento', modelo_nome: 'Certificado de participação', titulo: 'Certificado — Semana', emitido_em: '2026-11-09T10:00:00',
  aluno: { nome: 'Maria Silva', matricula: '2026001', curso_nome: 'Pedagogia', turma: 'PED 7' },
  protocolo: { numero: '2026.000010', tipo_id: 'segunda_chamada', tipo_nome: 'Segunda chamada', aberto_em: '2026-11-03T19:40:00', status: 'concluido', decisao: 'deferido', parecer_final: null,
    dados: { avaliacao: 'AV1', data_avaliacao: '2026-11-03', agendamento: { data_prova: '2026-11-20', horario: '19h' } } },
  evento: { titulo: 'Semana Acadêmica', data: '20/11/2026', local_frase: ', em Auditório', carga_horaria: '4' },
  layout: { titulo: 'Certificado', orientacao: 'paisagem', paragrafos: ['Certificamos que {{aluno.nome}} participou de "{{evento.titulo}}" em {{evento.data}}{{evento.local_frase}}, {{evento.carga_horaria}} h.'] },
};

describe('modelos editáveis', () => {
  it('preenche campos, formata datas e trata ausentes', () => {
    expect(preencherModelo('{{aluno.nome}} ({{aluno.matricula}}) — {{aluno.curso}}', base)).toBe('Maria Silva (2026001) — Pedagogia');
    expect(preencherModelo('Prova em {{dados.data_avaliacao}}, nova em {{agendamento.data_prova}} às {{agendamento.horario}}', base)).toBe('Prova em 03/11/2026, nova em 20/11/2026 às 19h');
    expect(preencherModelo('Decisão: {{protocolo.decisao}}. Parecer: {{protocolo.parecer}}', base)).toBe('Decisão: DEFERIDO. Parecer: sem observações.');
    expect(preencherModelo('Local{{evento.local_frase}}; inexistente: {{nao.existe}}', { ...base, evento: { ...base.evento!, local_frase: '' } })).toBe('Local; inexistente: -');
    expect(preencherModelo('{{ aluno.nome }}', base)).toBe('Maria Silva');
  });
  it('gera o certificado em paisagem de forma determinística (mesmo snapshot ⇒ mesmos bytes)', async () => {
    const entrada = {
      snapshot: base, codigo: 'IPD-ABCD-EFGH', status: 'assinado' as const, urlValidacao: 'https://x/validar/IPD-ABCD-EFGH',
      assinaturas: [{ ordem: 1, papel: 'institucional', cargo: 'Direção Acadêmica', nome_signatario: 'Profa. Fulana', status: 'assinado' as const, assinado_em: '2026-11-09T13:00:00Z' }],
    };
    const a = await renderDocumentoPdf(entrada);
    const b = await renderDocumentoPdf(entrada);
    expect(a.length).toBeGreaterThan(1000);
    expect(Buffer.from(a).equals(Buffer.from(b))).toBe(true);
    expect(Buffer.from(a).toString('latin1')).toMatch(/\/MediaBox \[0 0 841\.8\d* 595\.2\d*\]/);
  });
});
