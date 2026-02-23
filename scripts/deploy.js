import fs from "fs";
import path from "path";
import mime from "mime-types";
import { Readable } from "stream";
import { TurboFactory } from "@ardrive/turbo-sdk";

// Este pequeño script se inyecta en cada HTML para
// re-construir la URL en Arweave sin perder el TxID.
const navFixScript = `
<script>
  document.addEventListener('click', function(e) {
    const a = e.target.closest('a');
    if (!a) return;
    const href = a.getAttribute('href');
    if (href && href.startsWith('/')) {
      e.preventDefault();
      const segs = location.pathname.split('/').filter(Boolean);
      const tx = segs[0] || '';
      const pathPart = href === '/' ? '/' : href;
      const newUrl = tx ? '/' + tx + pathPart : pathPart;
      location.href = newUrl;
    }
  });
</script>
`;

async function deploy() {
  // 1. Leer y validar wallet.json
  const walletPath = "./wallet.json";
  if (!fs.existsSync(walletPath)) {
    throw new Error("❌ No se encuentra wallet.json en la raíz del proyecto");
  }
  const jwk = JSON.parse(fs.readFileSync(walletPath, "utf8"));

  // 2. Inicializar Turbo con tu clave
  const turbo = TurboFactory.authenticated({ privateKey: jwk });
  const outDir = path.resolve("./out");

  // 3. Construir el objeto base del manifest
  const manifest = {
    manifest: "arweave/paths",
    version: "0.2.0",
    index: { path: "" },
    paths: {},
  };

  // 4. Función recursiva que sube cada archivo de out/
  async function walkAndUpload(dir) {
    const entries = fs.readdirSync(dir);

    for (const name of entries) {
      const fullPath = path.join(dir, name);
      const stat = fs.statSync(fullPath);

      if (stat.isDirectory()) {
        await walkAndUpload(fullPath);
        continue;
      }

      // 4.1 Path relativo dentro de out/, siempre con "/"
      const relPath = path.relative(outDir, fullPath).split(path.sep).join("/");

      // 4.2 Determinar MIME con fallback manual
      const ext = path.extname(fullPath).toLowerCase();
      let contentType = mime.lookup(fullPath) || "application/octet-stream";
      if (contentType === "application/octet-stream") {
        if (ext === ".css") contentType = "text/css";
        else if (ext === ".js") contentType = "application/javascript";
        else if (ext === ".html") contentType = "text/html";
        else if (ext === ".ico") contentType = "image/x-icon";
        else if (ext === ".png") contentType = "image/png";
        else if (ext === ".jpg" || ext === ".jpeg") contentType = "image/jpeg";
        else if (ext === ".svg") contentType = "image/svg+xml";
      }

      let upload;

      if (ext === ".html") {
        // 4.3 Leer, parchear y subir HTML con navFixScript
        const original = fs.readFileSync(fullPath, "utf8");
        const patched = original.replace(/<\/head>/i, `${navFixScript}</head>`);
        const buffer = Buffer.from(patched, "utf8");

        upload = await turbo.uploadFile({
          fileStreamFactory: () => Readable.from(buffer),
          fileSizeFactory: () => buffer.length,
          dataItemOpts: {
            tags: [{ name: "Content-Type", value: contentType }],
          },
        });
      } else {
        // 4.4 Subida normal para CSS, JS, imágenes, etc.
        upload = await turbo.uploadFile({
          fileStreamFactory: () => fs.createReadStream(fullPath),
          fileSizeFactory: () => stat.size,
          dataItemOpts: {
            tags: [{ name: "Content-Type", value: contentType }],
          },
        });
      }

      console.log(`↑ Uploaded ${relPath} → ${upload.id}`);
      manifest.paths[relPath] = { id: upload.id };

      // 4.5 Mapear carpetas con index.html para evitar 404 en /cv/
      if (relPath.endsWith("index.html")) {
        const folderSlash = relPath.replace(/\/index\.html$/, "/"); // "cv/"
        manifest.paths[folderSlash] = manifest.paths[relPath];
        manifest.paths[folderSlash.slice(0, -1)] = manifest.paths[relPath]; // "cv"
      }
    }
  }

  await walkAndUpload(outDir);

  // 5. Asignar index.html a la raíz
  if (!manifest.paths["index.html"]) {
    throw new Error("❌ No se encontró index.html dentro de ./out");
  }
  manifest.index.path = "index.html";

  // 6. Escribir manifest.json localmente
  fs.writeFileSync("manifest.json", JSON.stringify(manifest, null, 2), "utf8");
  console.log("📑 manifest.json generado.");

  // 7. Subir manifest.json con su MIME correcto
  const statMf = fs.statSync("manifest.json");
  const manifestUpload = await turbo.uploadFile({
    fileStreamFactory: () => fs.createReadStream("manifest.json"),
    fileSizeFactory: () => statMf.size,
    dataItemOpts: {
      tags: [
        {
          name: "Content-Type",
          value: "application/x.arweave-manifest+json",
        },
      ],
    },
  });

  console.log("🔄 Manifest subido correctamente.");
  console.log(
    `View your deployment at: https://arweave.net/${manifestUpload.id}\n`,
  );
}

deploy().catch((err) => {
  console.error("🚨 Error en el deploy:", err);
  process.exit(1);
});
