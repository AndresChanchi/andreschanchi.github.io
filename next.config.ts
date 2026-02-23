// next.config.ts
import withRspack from "next-rspack";
import type { NextConfig } from "next";

const nextConfig: NextConfig = withRspack({
  output: "export", // Genera HTML estático para Arweave
  assetPrefix: "./", // Rutas relativas en el HTML exportado
  trailingSlash: true, // Fuerza que todas las rutas terminen en /
  images: {
    unoptimized: true, // Necesario para export sin SSR
  },
  experimental: {
    // algun día no se carayo
  },
});

export default nextConfig;
