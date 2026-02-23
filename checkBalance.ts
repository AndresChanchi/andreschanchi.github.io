import Arweave from "arweave";
import { TurboFactory, ArweaveSigner } from "@ardrive/turbo-sdk";
import { readFileSync, existsSync } from "fs";

const arweave = Arweave.init({
  host: "arweave.net",
  port: 443,
  protocol: "https",
});

async function checkBalance() {
  try {
    if (!existsSync("./wallet.json")) {
      throw new Error("❌ wallet.json no encontrado en la raíz del proyecto");
    }

    const jwk = JSON.parse(readFileSync("./wallet.json", "utf8"));

    // 🪙 Saldo en Arweave
    const address = await arweave.wallets.jwkToAddress(jwk);
    const winston = await arweave.wallets.getBalance(address);
    const ar = arweave.ar.winstonToAr(winston);

    console.log(`🪙 Dirección: ${address}`);
    console.log(`💰 Saldo en Arweave: ${ar} AR`);

    // ⚡ Saldo en Turbo Credits
    const signer = new ArweaveSigner(jwk);
    const turbo = TurboFactory.authenticated({ signer });
    const { winc } = await turbo.getBalance();
    const turboAR = arweave.ar.winstonToAr(winc.toString());

    console.log(`⚡ Saldo en Turbo Credits: ${turboAR} AR`);
  } catch (error) {
    console.error("❌ Error al consultar saldos:", error.message);
  }
}

checkBalance();
