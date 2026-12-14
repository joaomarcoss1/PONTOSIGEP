import { describe, expect, it } from 'vitest';
import { disciplinasDoProfessor, turmaCoerente, turmasParaDisciplina } from './lancamentoExtra';

const materias = [
  { id: 'psi', nome: 'Psicologia Jurídica', curso_id: 'dir' },
  { id: 'log', nome: 'Logística Empresarial', curso_id: 'adm' },
  { id: 'libras', nome: 'LIBRAS', curso_id: 'dir' },
  { id: 'penal3', nome: 'Direito Penal III', curso_id: 'dir' },
];
const turmas = [
  { id: 'adm4', nome: 'ADM 4º Período', curso_id: 'adm' },
  { id: 'adm6', nome: 'ADM 6º Período', curso_id: 'adm' },
  { id: 'dir4', nome: 'DIR 4º Período', curso_id: 'dir' },
  { id: 'dir8', nome: 'DIR 8º Período', curso_id: 'dir' },
  { id: 'ped2', nome: 'PED 2º Período', curso_id: 'ped' },
];
// Thais dá Psicologia Jurídica no DIR 4 e Logística no ADM 6 (professora de dois cursos).
const grade = [
  { professor_id: 'thais', materia_id: 'psi', turma_id: 'dir4' },
  { professor_id: 'thais', materia_id: 'log', turma_id: 'adm6' },
  { professor_id: 'cris', materia_id: 'libras', turma_id: 'dir4' },
];
const turmaMaterias = [{ turma_id: 'ped2', materia_id: 'libras' }];
const profMaterias = [{ professor_id: 'jaira', materia_id: 'penal3' }];

describe('lançamento de hora extra', () => {
  it('lista as disciplinas do professor em todos os cursos em que ele leciona', () => {
    expect(disciplinasDoProfessor('thais', materias, grade, []).map(m => m.id)).toEqual(['log', 'psi']);
    expect(disciplinasDoProfessor('jaira', materias, grade, profMaterias).map(m => m.id)).toEqual(['penal3']);
  });

  it('sugere a turma da grade do professor, seguindo o curso da disciplina', () => {
    expect(turmasParaDisciplina('psi', 'thais', materias, turmas, grade, []).map(t => t.id)).toEqual(['dir4']);
    expect(turmasParaDisciplina('log', 'thais', materias, turmas, grade, []).map(t => t.id)).toEqual(['adm6']);
  });

  it('sem grade do professor, usa as turmas vinculadas à disciplina', () => {
    expect(turmasParaDisciplina('libras', 'outra', materias, turmas, grade, turmaMaterias).map(t => t.id)).toEqual(['dir4', 'ped2']);
  });

  it('sem vínculo nenhum, oferece só turmas do curso da disciplina', () => {
    expect(turmasParaDisciplina('penal3', 'jaira', materias, turmas, grade, []).map(t => t.id)).toEqual(['dir4', 'dir8']);
  });

  it('recusa disciplina de Direito em turma de ADM sem vínculo', () => {
    expect(turmaCoerente('psi', 'adm4', materias, turmas, grade, [])).toBe(false);
    expect(turmaCoerente('psi', 'dir4', materias, turmas, grade, [])).toBe(true);
    expect(turmaCoerente('penal3', 'dir8', materias, turmas, grade, [])).toBe(true);
    expect(turmaCoerente('libras', 'ped2', materias, turmas, grade, turmaMaterias)).toBe(true);
  });
});
