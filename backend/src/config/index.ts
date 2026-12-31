import { env } from './env';

const config = {
  node_env: env.NODE_ENV,
  is_production: env.NODE_ENV === 'production',
  host: env.HOST,
  port: env.PORT,
  log_level: env.LOG_LEVEL,
  database_url: env.DATABASE_URL,
  redis_url: env.REDIS_URL,
  cors_origins: env.CORS_ORIGINS,
  trust_proxy: env.TRUST_PROXY,
  jwt: {
    access_secret: env.JWT_ACCESS_SECRET,
    admin_secret: env.JWT_ADMIN_SECRET,
  },
  encryption_key: env.ENCRYPTION_KEY,
  google_client_ids: env.GOOGLE_CLIENT_IDS,
  firebase_credentials_file: env.FIREBASE_CREDENTIALS_FILE,
  public_url: env.PUBLIC_URL,
  upload_dir: env.UPLOAD_DIR,
  ffmpeg_path: env.FFMPEG_PATH,
  ffprobe_path: env.FFPROBE_PATH,
  email: {
    from: env.EMAIL_FROM,
    user: env.SMTP_USER,
    pass: env.SMTP_PASS,
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
  },
};

export default config;
