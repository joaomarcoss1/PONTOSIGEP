import { toast } from '@/hooks/use-toast';

/** Aviso padrão quando um PDF/Excel não pôde ser gerado (o clique nunca deve "não fazer nada"). */
export function avisarFalhaExportacao(tipo: 'PDF' | 'Excel', erro: unknown) {
  console.error(`Falha ao gerar ${tipo}`, erro);
  toast({
    title: `Não foi possível gerar o ${tipo}`,
    description: 'Recarregue a página (F5) e tente de novo. Se continuar, avise a secretaria.',
    variant: 'destructive',
  });
}
