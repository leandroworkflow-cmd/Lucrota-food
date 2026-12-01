import { clienteServico } from '../../../lib/servidor';
import { cotarFrete } from '../../../lib/frete-servidor';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';
export const maxDuration = 30;

// Cotação do frete para a tela do cliente: mesma conta do pedido, então o valor mostrado é o valor cobrado.
const janela = new Map();
function limitado(ip) {
  const agora = Date.now();
  const lista = (janela.get(ip) || []).filter((t) => agora - t < 60000);
  lista.push(agora);
  janela.set(ip, lista);
  if (janela.size > 2000) janela.clear();
  return lista.length > 20;
}

export async function POST(request) {
  const admin = clienteServico();
  if (!admin) return Response.json({ error: 'Serviço indisponível.' }, { status: 503 });
  const ip = (request.headers.get('x-forwarded-for') || '').split(',')[0].trim() || 'desconhecido';
  if (limitado(ip)) return Response.json({ error: 'Muitas consultas. Aguarde um instante.' }, { status: 429 });
  let body;
  try { body = await request.json(); } catch { return Response.json({ error: 'Requisição inválida.' }, { status: 400 }); }
  const { data: loja } = await admin
    .from('dl_lojas')
    .select('id,cidade,endereco,bairro,lat,lng')
    .eq('slug', String(body?.slug || ''))
    .maybeSingle();
  if (!loja) return Response.json({ error: 'Loja não encontrada.' }, { status: 404 });
  const cot = await cotarFrete(loja, {
    lat: body?.lat,
    lng: body?.lng,
    endereco: String(body?.endereco || '').slice(0, 200),
    bairro: String(body?.bairro || '').slice(0, 80),
  });
  if (cot.erro) return Response.json({ error: cot.erro }, { status: 422 });
  return Response.json({ cliente: cot.frete.cliente, km: cot.frete.km, aproximado: cot.aproximada }, { headers: { 'Cache-Control': 'no-store' } });
}
