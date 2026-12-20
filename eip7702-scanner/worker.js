// eip7702-guard-x402 — EIP-7702 delegation scanner (Cloudflare Worker)
// Live: https://eip7702-guard-x402.arrheniusquark.workers.dev
// Beta / unaudited. Not a formal audit, not financial advice.
//
// Routes:
//   GET /       free manifest (this service, price, payTo)
//   GET /demo   free sample response (rollout in progress on the live
//               deployment; at last check /demo still returned 402)
//   GET /scan?address=0x...&chain=ethereum|base
//               0.03 USDC via x402 (Base USDC, exact scheme)
//
// EIP-7702: a delegated EOA has code 0xef0100 || delegate (20 bytes).

const PAY_TO = "0xC52A58dd1b94c5d66347ab57760B493bE8598310";
const USDC_BASE = "0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913";
const PRICE = "30000"; // 0.03 USDC (6 decimals)
const RPC = {
  ethereum: "https://eth.llamarpc.com",
  base: "https://mainnet.base.org",
};

function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function paymentRequired(resource) {
  return json(
    {
      x402Version: 1,
      error: "payment required",
      accepts: [
        {
          scheme: "exact",
          network: "base",
          maxAmountRequired: PRICE,
          resource,
          description:
            "EIP-7702 delegation guard: detect delegated EOAs and delegate contracts on Base and Ethereum",
          mimeType: "application/json",
          payTo: PAY_TO,
          maxTimeoutSeconds: 60,
          asset: USDC_BASE,
          extra: { name: "USD Coin", version: "2" },
        },
      ],
    },
    402,
  );
}

async function getCode(chain, address) {
  const res = await fetch(RPC[chain], {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      jsonrpc: "2.0",
      id: 1,
      method: "eth_getCode",
      params: [address, "latest"],
    }),
  });
  const data = await res.json();
  return data.result || "0x";
}

function analyze(address, chain, code) {
  const delegated = code.toLowerCase().startsWith("0xef0100");
  return {
    address,
    chain,
    delegated,
    delegate: delegated ? "0x" + code.slice(8, 48) : null,
    code,
    note: delegated
      ? "EIP-7702 delegation designator found (0xef0100). Review the delegate contract before signing."
      : "No EIP-7702 delegation designator found.",
  };
}

export default {
  async fetch(request) {
    const url = new URL(request.url);

    if (url.pathname === "/") {
      return json({
        name: "eip7702-guard-x402",
        description:
          "EIP-7702 delegation guard: detect delegated EOAs and delegate contracts on Base and Ethereum",
        price: "0.03 USDC",
        payTo: PAY_TO,
        asset: USDC_BASE,
        network: "base",
        routes: { demo: "/demo", scan: "/scan?address=0x...&chain=ethereum|base" },
        disclaimer: "Beta/unaudited, not financial advice, no guaranteed earnings.",
      });
    }

    if (url.pathname === "/demo") {
      return json({
        demo: true,
        ...analyze(
          "0x0000000000000000000000000000000000000000",
          "base",
          "0xef01000000000000000000000000000000000000000000",
        ),
      });
    }

    if (url.pathname === "/scan") {
      if (!request.headers.get("x-payment")) {
        return paymentRequired(url.origin + "/scan");
      }
      const address = url.searchParams.get("address") || "";
      const chain = url.searchParams.get("chain") || "base";
      if (!/^0x[0-9a-fA-F]{40}$/.test(address) || !RPC[chain]) {
        return json({ error: "address (0x + 40 hex) and chain=ethereum|base required" }, 400);
      }
      const code = await getCode(chain, address);
      return json(analyze(address, chain, code));
    }

    return json({ error: "not found" }, 404);
  },
};
