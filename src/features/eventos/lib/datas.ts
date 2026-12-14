const FMT_DIA = new Intl.DateTimeFormat('pt-BR', { timeZone: 'America/Fortaleza', weekday: 'long', day: '2-digit', month: 'long' });
const FMT_HORA = new Intl.DateTimeFormat('pt-BR', { timeZone: 'America/Fortaleza', hour: '2-digit', minute: '2-digit' });
const FMT_CURTO = new Intl.DateTimeFormat('pt-BR', { timeZone: 'America/Fortaleza', day: '2-digit', month: 'short' });
const partes = (iso: string) => new Intl.DateTimeFormat('pt-BR', { timeZone: 'America/Fortaleza', day: '2-digit', month: 'short' }).formatToParts(new Date(iso));

const inicial = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);
export const diaPorExtenso = (iso: string) => inicial(FMT_DIA.format(new Date(iso)));
export const hora = (iso: string) => FMT_HORA.format(new Date(iso));
export const diaCurto = (iso: string) => FMT_CURTO.format(new Date(iso)).replace('.', '');
export const diaNumero = (iso: string) => partes(iso).find((p) => p.type === 'day')?.value ?? '';
export const mesCurto = (iso: string) => (partes(iso).find((p) => p.type === 'month')?.value ?? '').replace('.', '').toUpperCase();

export function periodo(inicio: string, fim: string) {
  const mesmoDia = diaCurto(inicio) === diaCurto(fim);
  return mesmoDia ? `${diaPorExtenso(inicio)} · ${hora(inicio)}–${hora(fim)}` : `${diaCurto(inicio)} ${hora(inicio)} a ${diaCurto(fim)} ${hora(fim)}`;
}

/** "YYYY-MM-DDTHH:mm" no horário de Fortaleza (para <input type="datetime-local">) e o inverso, em ISO com -03:00. */
export function paraInputLocal(iso: string | null | undefined) {
  if (!iso) return '';
  const d = new Date(new Date(iso).getTime() - 3 * 3600_000);
  return d.toISOString().slice(0, 16);
}
export const deInputLocal = (v: string) => (v ? `${v}:00-03:00` : '');
export const dataHora = (iso: string) => `${diaCurto(iso)} às ${hora(iso)}`;
