import cookieParser from 'cookie-parser';
import cors from 'cors';
import express from 'express';
import helmet from 'helmet';
import swaggerUi from 'swagger-ui-express';
import globalErrorHandler from './app/middlewares/globalErrorHandler';
import notFoundRoute from './app/middlewares/notFoundRoute';
import { HealthRoutes } from './app/modules/system/system.route';
import { ShareRoutes } from './app/modules/share/share.route';
import config from './config';
import { buildOpenApi } from './openapi/registry';
import router from './routes';
import { requestLogger } from './shared/morgen';
import { FILES_PATH, PUBLIC_DIR } from './util/storage';

const app = express();

app.set('trust proxy', config.trust_proxy);
app.disable('x-powered-by');

app.use(requestLogger);
app.use(helmet());
app.use(cors({ origin: config.cors_origins, credentials: true }));
app.use(express.json({ limit: '200kb' }));
app.use(cookieParser());

app.use(HealthRoutes);
app.use('/api/v1', router);
app.use('/share', ShareRoutes);
// Finished pictures never change, and the admin site loads them from another address.
app.use(
  FILES_PATH,
  helmet.crossOriginResourcePolicy({ policy: 'cross-origin' }),
  express.static(PUBLIC_DIR, { immutable: true, maxAge: '365d', index: false }),
);

if (!config.is_production) {
  const document = buildOpenApi();
  app.get('/openapi.json', (_req, res) => {
    res.json(document);
  });
  app.use('/docs', swaggerUi.serve, swaggerUi.setup(document));
}

app.use(notFoundRoute);
app.use(globalErrorHandler);

export default app;
