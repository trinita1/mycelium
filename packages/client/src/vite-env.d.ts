/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_WALLETCONNECT_PROJECT_ID: string;
  readonly VITE_PLANT_SYSTEM_ADDRESS: string;
  readonly VITE_EVOLVE_SYSTEM_ADDRESS: string;
  readonly VITE_FUSION_SYSTEM_ADDRESS: string;
  readonly VITE_RENDER_SYSTEM_ADDRESS: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
