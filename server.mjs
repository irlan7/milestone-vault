import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const WEB_DIR = path.join(__dirname, 'web');
const PORT = Number(process.env.PORT || 3010);
const HOST = '127.0.0.1';

const PROTOCOL_INFO = {
  name: 'Milestone Vault',
  network: 'Cardano Preprod Testnet',
  pauseProtocol: false,
  repoUrl: 'https://github.com/irlan7/milestone-vault',
  dappUrl: 'https://milestone.quantumpaychain.org',
  videoUrl: 'https://youtu.be/P0rg7YZcXD0',
  tests: {
    aikenChecksPassed: 13,
    offChainTestsPassed: 11,
  },
  preprodProof: {
    createTx: '683739a041de67e66cbaf2e94387bfcc8fe908342b82166b478512e4f34058a8',
    redeemTx: 'f0d0aaa6f56601829fb1f978f03637ff844a556033f613f107d55e9fd9fa1a0e',
  },
  businessModel: {
    defaultFeeBps: 150,
    minFeeLovelace: 2000000,
    targetSegments: [
      'B2B Software & Agency Milestone Settlements',
      'Supply-Chain & Commercial Vendor Tranches',
      'Web3 Ecosystem & DAO Grant Disbursements',
    ],
    tiers: [
      { id: 'starter', name: 'Starter Escrow', feeBps: 150, minFeeAda: 2, monthlySaasUsd: 0 },
      { id: 'growth', name: 'B2B Team', feeBps: 100, minFeeAda: 2, monthlySaasUsd: 49 },
      { id: 'enterprise', name: 'White-Label / Grant Ops', feeBps: 50, minFeeAda: 1, monthlySaasUsd: 199 },
    ],
  },
};

function computeQuote(ada, bps, minFeeAda) {
  const grossLov = Math.max(0, Math.round(Number(ada || 0) * 1_000_000));
  const cleanBps = Math.max(0, Math.min(2500, Math.round(Number(bps ?? 150))));
  const minFeeLov = Math.max(0, Math.round(Number(minFeeAda ?? 2) * 1_000_000));
  const bpsFeeLov = Math.floor((grossLov * cleanBps) / 10_000);
  const feeLov = grossLov > 0 ? Math.max(bpsFeeLov, minFeeLov) : 0;
  const netLov = Math.max(0, grossLov - feeLov);

  return {
    grossLovelace: grossLov,
    feeLovelace: feeLov,
    netLovelace: netLov,
    grossAda: +(grossLov / 1e6).toFixed(6),
    feeAda: +(feeLov / 1e6).toFixed(6),
    netAda: +(netLov / 1e6).toFixed(6),
    effectiveFeePercent: grossLov > 0 ? +((feeLov / grossLov) * 100).toFixed(3) : 0,
  };
}

function sendJson(res, statusCode, payload) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  res.end(JSON.stringify(payload, null, 2));
}

const server = http.createServer((req, res) => {
  const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);

  if (url.pathname === '/api/health') {
    return sendJson(res, 200, {
      status: 'ok',
      service: 'milestone-vault-backend',
      timestamp: new Date().toISOString(),
    });
  }

  if (url.pathname === '/api/protocol-summary') {
    return sendJson(res, 200, PROTOCOL_INFO);
  }

  if (url.pathname === '/api/quote') {
    const ada = parseFloat(url.searchParams.get('ada') || '100');
    const bps = parseInt(url.searchParams.get('bps') || '150', 10);
    const minFee = parseFloat(url.searchParams.get('minFee') || '2');
    const vaultsPerMonth = Math.max(1, parseInt(url.searchParams.get('vaultsPerMonth') || '100', 10));

    const single = computeQuote(ada, bps, minFee);
    const monthlyVolumeAda = +(single.grossAda * vaultsPerMonth).toFixed(2);
    const monthlyTreasuryAda = +(single.feeAda * vaultsPerMonth).toFixed(2);
    const annualTreasuryAda = +(monthlyTreasuryAda * 12).toFixed(2);

    return sendJson(res, 200, {
      singleVault: single,
      projection: {
        vaultsPerMonth,
        monthlyVolumeAda,
        monthlyTreasuryAda,
        annualTreasuryAda,
      },
    });
  }

  const safePath = url.pathname === '/' ? '/index.html' : url.pathname;
  const filePath = path.join(WEB_DIR, path.normalize(safePath).replace(/^(\.\.[/\\])+/, ''));

  fs.readFile(filePath, (err, data) => {
    if (err) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not Found');
      return;
    }
    const ext = path.extname(filePath);
    const mime =
      ext === '.html' ? 'text/html; charset=utf-8' :
      ext === '.json' ? 'application/json; charset=utf-8' :
      ext === '.js' ? 'application/javascript; charset=utf-8' :
      ext === '.css' ? 'text/css; charset=utf-8' :
      'application/octet-stream';
    res.writeHead(200, { 'Content-Type': mime });
    res.end(data);
  });
});

server.listen(PORT, HOST, () => {
  console.log(`Milestone Vault backend + UI listening on http://${HOST}:${PORT}`);
});
