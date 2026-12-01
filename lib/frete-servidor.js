import { distanciaM, noBrasil } from './geo';
import { distanciaDeRotaKm, geocodificar } from './geo-servidor';
import { calcularFrete } from './frete';

const temCoord = (p) => Number.isFinite(p?.lat) && Number.isFinite(p?.lng);

// Ponto da loja: o pino salvo no painel; sem pino, tenta achar pelo endereço (sem gravar nada).
export async function pontoDaLoja(loja) {
  if (temCoord(loja)) return { lat: Number(loja.lat), lng: Number(loja.lng) };
  const g = await geocodificar([loja.endereco, loja.bairro, loja.cidade, 'Brasil'].filter(Boolean).join(', '), 2000);
  return g ? { lat: g.lat, lng: g.lng } : null;
}

// Onde entregar: GPS do cliente (se plausível) ou o endereço digitado. Se a busca com número falhar,
// tenta só a rua e, por último, o bairro (mais aproximado), antes de desistir.
export async function localizarDestino(loja, origem, { lat, lng, endereco, bairro } = {}) {
  const perto = (p) => !origem || distanciaM(p, origem) < 60000;
  const la = Number(lat);
  const ln = Number(lng);
  if (lat != null && lat !== '' && noBrasil(la, ln) && perto({ lat: la, lng: ln })) return { lat: la, lng: ln, fonte: 'gps' };

  const rua = String(endereco || '').trim();
  const semNumero = rua.replace(/[,\s-]*\d.*$/, '').trim();
  const bai = String(bairro || '').trim();
  const tentativas = [
    { fonte: 'endereco', partes: [rua, bai, loja.cidade, 'Brasil'] },
    { fonte: 'rua', partes: semNumero.length >= 5 && semNumero !== rua ? [semNumero, bai, loja.cidade, 'Brasil'] : [] },
    { fonte: 'bairro', partes: bai ? [bai, loja.cidade, 'Brasil'] : [] },
  ];
  const vistos = new Set();
  for (const t of tentativas) {
    const texto = t.partes.filter(Boolean).join(', ');
    if (!t.partes.length || vistos.has(texto)) continue;
    vistos.add(texto);
    const g = await geocodificar(texto, 1800);
    if (g && perto(g)) return { lat: g.lat, lng: g.lng, fonte: t.fonte };
  }
  return null;
}

// Frete de um pedido: mede a rota loja → cliente e aplica a regra. Mesma função para a cotação e para o pedido.
// Sem o ponto da loja não dá para medir (cobra a faixa fixa); sem o ponto do cliente, pede para ele corrigir o endereço.
export async function cotarFrete(loja, entrada) {
  const origem = await pontoDaLoja(loja);
  const destino = await localizarDestino(loja, origem, entrada);
  if (!destino && origem) {
    return { erro: 'Não consegui localizar o seu endereço. Ative a localização do aparelho ou confira rua, número e bairro.' };
  }
  let km = null;
  let aproximada = false;
  if (origem && destino) {
    const r = await distanciaDeRotaKm(origem, destino);
    km = r.km;
    aproximada = r.aproximada || destino.fonte === 'bairro';
  }
  if (!origem) console.error('Frete sem ponto da loja (marque no painel):', loja.id);
  return { frete: calcularFrete(km), origem, destino, aproximada };
}
