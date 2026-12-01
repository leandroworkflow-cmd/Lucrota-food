// Frete por distância (funções puras, sem imports). O servidor SEMPRE recalcula; a tela só mostra.
//
// Regra (o que o CLIENTE paga; a plataforma fica com R$ 0,60 de cada entrega e o resto é do entregador):
//  - Até 3,5 km: R$ 6,00 fixos            → entregador R$ 5,40 + plataforma R$ 0,60.
//  - Acima de 3,5 km: R$ 2,00 de base + R$ 1,20 por km rodado (todos os km, não só os que passam de 3,5).
//    Ex.: 4 km = 2,00 + 4 × 1,20 = R$ 6,80 → entregador R$ 6,20 + plataforma R$ 0,60.

export const FRETE = {
  ATE_KM: 3.5, // até esta distância o valor é fixo
  FIXO_CLIENTE: 6.0, // valor fixo pago pelo cliente até ATE_KM
  BASE_KM: 2.0, // base da fórmula acima de ATE_KM
  POR_KM: 1.2, // R$ por km rodado acima de ATE_KM
  PLATAFORMA: 0.6, // fica com a plataforma em toda entrega
};

const r2 = (n) => Math.round((Number(n) || 0) * 100) / 100;

// km: distância loja → cliente em quilômetros. Sem distância válida, cobra a faixa fixa.
// Devolve { km, entregador, plataforma, cliente } já arredondados em centavos.
export function calcularFrete(km) {
  const d = km === null || km === undefined || km === '' ? NaN : Number(km);
  const valida = Number.isFinite(d) && d >= 0;
  const cliente = valida && d > FRETE.ATE_KM ? r2(FRETE.BASE_KM + d * FRETE.POR_KM) : FRETE.FIXO_CLIENTE;
  const plataforma = r2(FRETE.PLATAFORMA);
  return {
    km: valida ? Math.round(d * 100) / 100 : null,
    entregador: r2(cliente - plataforma),
    plataforma,
    cliente,
  };
}

// Menor valor que o cliente pode pagar (mostrado antes de saber o endereço).
export const FRETE_MINIMO = calcularFrete(0).cliente; // 6,00
