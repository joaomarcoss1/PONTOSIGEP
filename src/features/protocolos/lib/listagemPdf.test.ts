import { describe, expect, it } from 'vitest';
import { cursoDoCadastro, lerListagem, semNomesRepetidos, situacaoCadastro } from './listagemPdf';

const linhas = [
  ['LISTAGEM ALUNOS'],
  ['Filtros utilizados: #Curso: DIREITO'],
  ['CURSO:', 'DIREITO'],
  ['TURMA: DIREITO 2023.1', 'TURNO: Noite', 'BLOCO DO PERÍODO LETIVO: 8'],
  ['MATRÍCULA', 'ALUNO', 'SITUAÇÃO', 'MATRÍCULA', 'ALUNO', 'SITUAÇÃO'],
  ['11111111', 'ANA MARIA DA SILVA', 'MATRICULADO', '22222222', 'JOSÉ  DE   SOUZA', 'TRANCADO'],
  ['33333333 PEDRO ALVES', 'MATRICULADO'],
  ['QUANTIDADE DE ALUNOS: 3'],
  ['CURSO: DIREITO'],
  ['TURMA: DIREITO 2025.1', 'TURNO: Noite', 'BLOCO DO PERÍODO LETIVO: 4'],
  ['44444444', 'ANA MARIA DA SILVA', 'MATRICULADO'],
];

describe('listagem de alunos em PDF', () => {
  it('lê matrícula, nome, situação e o bloco de cada turma', () => {
    const r = lerListagem(linhas);
    expect(r.map((a) => [a.matricula, a.nome, a.periodo, a.situacao])).toEqual([
      ['11111111', 'ANA MARIA DA SILVA', 8, 'MATRICULADO'],
      ['22222222', 'JOSÉ DE SOUZA', 8, 'TRANCADO'],
      ['33333333', 'PEDRO ALVES', 8, 'MATRICULADO'],
      ['44444444', 'ANA MARIA DA SILVA', 4, 'MATRICULADO'],
    ]);
    expect(r[0].curso).toBe('DIREITO');
    expect(r[3].turma).toBe('DIREITO 2025.1');
  });

  it('mantém um só registro por nome completo (o de matrícula mais recente)', () => {
    const { unicos, repetidos } = semNomesRepetidos(lerListagem(linhas));
    expect(unicos.map((a) => a.matricula).sort()).toEqual(['22222222', '33333333', '44444444']);
    expect(repetidos.map((a) => a.matricula)).toEqual(['11111111']);
  });

  it('converte curso e situação para o cadastro', () => {
    const cursos = [{ id: 'adm', nome: 'Administração' }, { id: 'dir', nome: 'Direito' }];
    expect(cursoDoCadastro('ADMINISTRAÇÃO', cursos)).toBe('adm');
    expect(cursoDoCadastro('DIREITO', cursos)).toBe('dir');
    expect(cursoDoCadastro('MEDICINA', cursos)).toBeNull();
    expect(situacaoCadastro('MATRICULADO')).toBe('ativo');
    expect(situacaoCadastro('TRANCADO')).toBe('trancado');
  });
});
