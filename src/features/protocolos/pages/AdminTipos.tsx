import { useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import { useToast } from '@/hooks/use-toast';
import { academicoDb } from '../api/db';
import { useCategoriasAC, useTipos, type CategoriaAC } from '../api/protocolos';
import { Carregando, Erro } from '../components/Estados';
import type { TipoProtocolo } from '../lib/types';
import { Secao } from '../components/Secao';

/** Ajustes dos tipos (textos, prazos, ativo) e das categorias de AC. Etapas e campos ficam na migration. */
export default function AdminTipos() {
  const { data: tipos, isLoading, error } = useTipos(true);
  const { data: categorias = [] } = useCategoriasAC();
  if (isLoading) return <Carregando />;
  if (error) return <Erro erro={error} />;
  return (
    <div className="space-y-6">
      <p className="text-sm text-muted-foreground">
        Prazos em dias úteis (calendário acadêmico). Lembretes saem pelo sino e por e-mail em dias úteis, das 8h às 18h; quando o atraso passa do limite,
        a Secretaria Acadêmica e a administração são avisadas.
      </p>
      {(tipos ?? []).map((t) => <TipoCard key={t.id} tipo={t} />)}
      <Secao titulo="Categorias de atividades complementares"><div className="space-y-2">{categorias.map((c) => <CategoriaLinha key={c.id} cat={c} />)}</div></Secao>
    </div>
  );
}

function TipoCard({ tipo }: { tipo: TipoProtocolo }) {
  const { toast } = useToast();
  const qc = useQueryClient();
  const [f, setF] = useState({
    ativo: tipo.ativo, descricao: tipo.descricao, instrucoes_aluno: tipo.instrucoes_aluno,
    prazo_analise_dias_uteis: tipo.prazo_analise_dias_uteis ?? tipo.prazo_resposta_dias_uteis,
    prazo_resposta_dias_uteis: tipo.prazo_resposta_dias_uteis, dias_regimentais: tipo.prazo_regimental?.dias_uteis ?? 0,
    lembrete_dias_antes: tipo.lembrete_dias_antes ?? 1, lembrete_repetir_dias: tipo.lembrete_repetir_dias ?? 2,
    escalar_apos_dias: tipo.escalar_apos_dias ?? 3, copia_secretaria: tipo.copia_secretaria ?? true,
  });
  async function salvar() {
    const { dias_regimentais, ...resto } = f;
    const { error } = await academicoDb.from('protocolo_tipos').update({
      ...resto,
      prazo_regimental: tipo.prazo_regimental ? { ...tipo.prazo_regimental, dias_uteis: dias_regimentais } : null,
    }).eq('id', tipo.id);
    if (error) return toast({ title: 'Não foi possível salvar', description: error.message, variant: 'destructive' });
    toast({ title: 'Tipo atualizado', description: 'Prazos novos valem a partir da próxima etapa de cada protocolo.' });
    void qc.invalidateQueries({ queryKey: ['protocolo_tipos'] });
  }
  const num = (k: keyof typeof f, rotulo: string, ajuda: string, min = 0) => (
    <div className="space-y-1">
      <Label className="text-xs">{rotulo}</Label>
      <Input className="inst-field h-10" type="number" min={min} value={f[k] as number} onChange={(e) => setF({ ...f, [k]: Number(e.target.value) })} />
      <p className="text-[11px] text-muted-foreground">{ajuda}</p>
    </div>
  );
  return (
    <Secao titulo={tipo.nome} acao={<label className="flex items-center gap-2 text-sm">Ativo <Switch checked={f.ativo} onCheckedChange={(v) => setF({ ...f, ativo: v })} /></label>}>
      <div className="space-y-4">
        <p className="text-xs text-muted-foreground">Fluxo: {tipo.etapas.map((e) => e.nome ?? e.setor).join(' → ')}</p>
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1"><Label className="text-xs">Descrição</Label><Input className="inst-field h-10" value={f.descricao} onChange={(e) => setF({ ...f, descricao: e.target.value })} /></div>
          <div className="space-y-1"><Label className="text-xs">Instruções ao aluno</Label><Textarea rows={2} className="rounded-md" value={f.instrucoes_aluno} onChange={(e) => setF({ ...f, instrucoes_aluno: e.target.value })} /></div>
        </div>
        <div className="grid gap-3 sm:grid-cols-3">
          {num('prazo_analise_dias_uteis', 'Prazo de cada etapa', 'Dias úteis que coordenação/setor têm para decidir.', 1)}
          {num('prazo_resposta_dias_uteis', 'Prazo do aluno (pendência)', 'Dias úteis para o aluno complementar.', 1)}
          {tipo.prazo_regimental ? num('dias_regimentais', 'Prazo regimental para abrir', 'Dias úteis após a data do fato; fora disso é marcado.') : <div />}
          {num('lembrete_dias_antes', 'Lembrar com antecedência', 'Dias antes do vencimento (0 = no dia).')}
          {num('lembrete_repetir_dias', 'Repetir lembrete a cada', 'Dias entre lembretes enquanto pendente.', 1)}
          {num('escalar_apos_dias', 'Escalonar após atraso de', 'Dias de atraso para avisar Secretaria e administração.')}
        </div>
        <label className="flex items-center justify-between gap-3 rounded-md border border-border px-3 py-2.5 text-sm">
          <span>Enviar cópia à Secretaria Acadêmica quando o aluno abrir <span className="block text-xs text-muted-foreground">A secretaria acompanha mesmo quando a 1ª etapa é da coordenação.</span></span>
          <Switch checked={f.copia_secretaria} onCheckedChange={(v) => setF({ ...f, copia_secretaria: v })} />
        </label>
        <Button size="sm" className="rounded-md" onClick={salvar}>Salvar</Button>
      </div>
    </Secao>
  );
}

function CategoriaLinha({ cat }: { cat: CategoriaAC }) {
  const { toast } = useToast();
  const qc = useQueryClient();
  const [limite, setLimite] = useState(cat.limite_horas);
  const [ativo, setAtivo] = useState(cat.ativo);
  async function salvar(patch: Partial<CategoriaAC>) {
    const { error } = await academicoDb.from('ac_categorias').update(patch).eq('id', cat.id);
    if (error) toast({ title: 'Não foi possível salvar', description: error.message, variant: 'destructive' });
    else void qc.invalidateQueries({ queryKey: ['ac_categorias'] });
  }
  return (
    <div className="flex flex-wrap items-center gap-2 text-sm">
      <span className="flex-1 min-w-[12rem]">{cat.nome}</span>
      <Input type="number" min={0} className="inst-field h-9 w-24" aria-label="Limite de horas" value={limite} onChange={(e) => setLimite(Number(e.target.value))} onBlur={() => limite !== cat.limite_horas && salvar({ limite_horas: limite })} />
      <span className="text-xs text-muted-foreground">h</span>
      <Switch checked={ativo} onCheckedChange={(v) => { setAtivo(v); void salvar({ ativo: v }); }} aria-label="Ativa" />
    </div>
  );
}
