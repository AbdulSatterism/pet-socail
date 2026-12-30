import { logger } from '@/shared/logger';

/** Runs `close` once on Ctrl+C, a container stop or a fatal error, then exits. */
export const onShutdown = (close: () => Promise<unknown>) => {
  let stopping = false;
  const stop = async (reason: string, code: number) => {
    if (stopping) return;
    stopping = true;
    logger.info({ reason }, 'stopping');
    // Do not hang forever on a stuck connection.
    setTimeout(() => process.exit(1), 10_000).unref();
    try {
      await close();
    } catch (err) {
      logger.error({ err }, 'could not stop cleanly');
      code = 1;
    }
    process.exit(code);
  };

  process.on('SIGINT', () => void stop('SIGINT', 0));
  process.on('SIGTERM', () => void stop('SIGTERM', 0));
  process.on('uncaughtException', err => {
    logger.fatal({ err }, 'uncaught exception');
    void stop('uncaughtException', 1);
  });
  process.on('unhandledRejection', err => {
    logger.fatal({ err }, 'unhandled rejection');
    void stop('unhandledRejection', 1);
  });
};
