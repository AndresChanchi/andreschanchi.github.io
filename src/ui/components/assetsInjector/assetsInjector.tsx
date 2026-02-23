"use client";
import { usePathname } from "next/navigation";

export default function AssetsInjector() {
  const pathname = usePathname();
  const depth = pathname.split("/").filter(Boolean).length;
  const prefix = Array(depth).fill("..").join("/") || ".";

  return (
    <>
      {/* Solución a rutas absolutas, relativas para arweave, arweave es poco tolerable carajo CSS */}
      <link rel="stylesheet" href={`${prefix}/output.css`} />

      {/* Js
      <script src={`${prefix}/main.js`} /> */}

      {/* Iconos a futuro
      <link rel="icon" href={`${prefix}/favicon.ico`} />*/}

      {/* Imágenes quizas a futuro no se....
      <meta property="og:image" content={`${prefix}/social-card.png`} /> */}
    </>
  );
}
