// Medición del tiempo de respuesta de la API REST (Danzas_RA_GE.WebApi) con k6.
//
// Uso (desde una PC conectada a la misma red que el servidor):
//   k6 run -e BASE_URL=https://app-danzas-ctc0hpdwavb3hrau.brazilsouth-01.azurewebsites.net --out csv=resultados/backend_k6.csv backend_k6.js
//
// Variables opcionales:
//   ITERACIONES   (por defecto 100)  solicitudes medidas por operación
//   CALENTAMIENTO (por defecto 5)    solicitudes previas por operación, excluidas
//
// Las solicitudes de calentamiento se etiquetan fase=calentamiento y las
// medidas fase=medicion; bench_stats.dart solo usa estas últimas.
import http from 'k6/http';
import { check } from 'k6';

const BASE = (__ENV.BASE_URL || 'https://app-danzas-ctc0hpdwavb3hrau.brazilsouth-01.azurewebsites.net').replace(/\/+$/, '');
const ITERACIONES = parseInt(__ENV.ITERACIONES || '100', 10);
const CALENTAMIENTO = parseInt(__ENV.CALENTAMIENTO || '5', 10);

const OPERACIONES = ['Danza/Listar', 'Danza/Recuperar', 'Ubicacion/Listar', 'Multimedia/Listar'];

// Un sub-umbral por operación hace que el resumen final de k6 muestre las
// estadísticas de cada una por separado (no se usan como criterio de éxito).
const thresholds = {};
for (const op of OPERACIONES) {
  thresholds[`http_req_duration{name:${op},fase:medicion}`] = ['max>=0'];
}

export const options = {
  scenarios: {
    medicion: {
      executor: 'per-vu-iterations',
      vus: 1, // solicitudes secuenciales: se mide latencia, no carga
      iterations: ITERACIONES,
      maxDuration: '30m',
    },
  },
  thresholds,
  summaryTrendStats: ['avg', 'min', 'med', 'max', 'p(90)', 'p(95)', 'count'],
};

function url(op, danzaId) {
  if (op === 'Danza/Recuperar') return `${BASE}/api/Danza/Recuperar/${danzaId}`;
  return `${BASE}/api/${op}`;
}

function pedir(op, danzaId, fase) {
  const res = http.get(url(op, danzaId), { tags: { name: op, fase } });
  check(res, { [`${op} responde 200`]: (r) => r.status === 200 });
  return res;
}

export function setup() {
  const lista = http.get(`${BASE}/api/Danza/Listar`, {
    tags: { name: 'Danza/Listar', fase: 'calentamiento' },
  });
  if (lista.status !== 200) {
    throw new Error(`No se pudo consultar ${BASE}/api/Danza/Listar (HTTP ${lista.status})`);
  }
  const danzas = lista.json();
  const primera = Array.isArray(danzas) && danzas.length > 0 ? danzas[0] : null;
  const danzaId = primera ? String(primera.danzaID ?? primera.DanzaID ?? '') : '';
  if (!danzaId) throw new Error('La respuesta de Danza/Listar no trae danzaID');

  for (let i = 0; i < CALENTAMIENTO; i++) {
    for (const op of OPERACIONES) pedir(op, danzaId, 'calentamiento');
  }
  return { danzaId };
}

export default function (data) {
  for (const op of OPERACIONES) pedir(op, data.danzaId, 'medicion');
}
