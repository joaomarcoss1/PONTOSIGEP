// Regras do lançamento de hora-aula extra / ajuste retroativo (Feriados e Ajustes).
// A folha classifica cada registro pelo curso da TURMA. Por isso a turma do
// lançamento precisa ser coerente com a disciplina: um professor que dá aula em
// mais de um curso tem a hora extra paga no curso da disciplina lançada.

export interface MateriaRef { id: string; nome: string; curso_id: string }
export interface TurmaRef { id: string; nome: string; curso_id: string }
export interface GradeRef { professor_id: string; materia_id: string | null; turma_id: string }
export interface TurmaMateriaRef { turma_id: string; materia_id: string }
export interface ProfessorMateriaRef { professor_id: string; materia_id: string }

/** Disciplinas que o professor leciona (grade + vínculo professor/matéria), em ordem alfabética. */
export function disciplinasDoProfessor(
  professorId: string,
  materias: MateriaRef[],
  grade: GradeRef[],
  professorMaterias: ProfessorMateriaRef[],
): MateriaRef[] {
  if (!professorId) return [];
  const ids = new Set<string>();
  for (const g of grade) if (g.professor_id === professorId && g.materia_id) ids.add(g.materia_id);
  for (const pm of professorMaterias) if (pm.professor_id === professorId) ids.add(pm.materia_id);
  return materias.filter(m => ids.has(m.id)).sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR'));
}

/**
 * Turmas válidas para a disciplina, da mais provável para a menos:
 * 1) turmas em que ESTE professor dá essa disciplina na grade;
 * 2) turmas vinculadas à disciplina (turma_materias ou grade de qualquer professor);
 * 3) turmas do mesmo curso da disciplina.
 * Nunca devolve turmas de outro curso sem vínculo com a disciplina.
 */
export function turmasParaDisciplina(
  materiaId: string,
  professorId: string,
  materias: MateriaRef[],
  turmas: TurmaRef[],
  grade: GradeRef[],
  turmaMaterias: TurmaMateriaRef[],
): TurmaRef[] {
  if (!materiaId) return [];
  const ordenar = (lista: TurmaRef[]) => [...lista].sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR', { numeric: true }));
  const porIds = (ids: Set<string>) => ordenar(turmas.filter(t => ids.has(t.id)));

  const doProfessor = new Set(
    grade.filter(g => g.materia_id === materiaId && g.professor_id === professorId).map(g => g.turma_id),
  );
  if (doProfessor.size) return porIds(doProfessor);

  const vinculadas = new Set<string>([
    ...turmaMaterias.filter(tm => tm.materia_id === materiaId).map(tm => tm.turma_id),
    ...grade.filter(g => g.materia_id === materiaId).map(g => g.turma_id),
  ]);
  if (vinculadas.size) return porIds(vinculadas);

  const curso = materias.find(m => m.id === materiaId)?.curso_id;
  return curso ? ordenar(turmas.filter(t => t.curso_id === curso)) : [];
}

/** true quando a turma é aceitável para a disciplina (mesma regra que o banco valida). */
export function turmaCoerente(
  materiaId: string,
  turmaId: string,
  materias: MateriaRef[],
  turmas: TurmaRef[],
  grade: GradeRef[],
  turmaMaterias: TurmaMateriaRef[],
): boolean {
  if (!materiaId || !turmaId) return false;
  const vinculada =
    turmaMaterias.some(tm => tm.materia_id === materiaId && tm.turma_id === turmaId) ||
    grade.some(g => g.materia_id === materiaId && g.turma_id === turmaId);
  if (vinculada) return true;
  const cursoMateria = materias.find(m => m.id === materiaId)?.curso_id;
  const cursoTurma = turmas.find(t => t.id === turmaId)?.curso_id;
  return !!cursoMateria && cursoMateria === cursoTurma;
}
