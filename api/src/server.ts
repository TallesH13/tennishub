import { ConfigError, loadConfig, loadEnvFile } from './config/env.js';
import { startServer } from './start.js';

try {
  loadEnvFile();
  await startServer(loadConfig());
} catch (error: unknown) {
  console.error(error instanceof ConfigError ? error.message : error);
  process.exit(1);
}
