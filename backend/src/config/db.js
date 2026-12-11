const { Pool } = require('pg');
require('dotenv').config();

function parseConnectionUrl(connectionString) {
  if (!connectionString) return null;
  try {
    return new URL(connectionString);
  } catch (_) {
    return null;
  }
}

function isRenderHost(host) {
  const normalizedHost = (host || '').toString().trim().toLowerCase();
  return normalizedHost === 'render.com' || normalizedHost.endsWith('.render.com');
}

function shouldForceSsl(connectionString) {
  if (process.env.NODE_ENV === 'production') return true;

  const parsedUrl = parseConnectionUrl(connectionString);
  const databaseHost = (process.env.DB_HOST || '').toString().trim().toLowerCase();
  const connectionHost = (parsedUrl?.hostname || '').toLowerCase();
  const sslMode = (parsedUrl?.searchParams.get('sslmode') || '').toLowerCase();
  const sslModes = ['allow', 'prefer', 'require', 'verify-ca', 'verify-full', 'no-verify'];

  return (
    isRenderHost(databaseHost) ||
    isRenderHost(connectionHost) ||
    sslModes.includes(sslMode)
  );
}

function removeConnectionStringSslOptions(connectionString) {
  const parsedUrl = new URL(connectionString);
  for (const option of ['sslmode', 'sslcert', 'sslkey', 'sslrootcert']) {
    parsedUrl.searchParams.delete(option);
  }
  return parsedUrl.toString();
}

function resolveSslConfig(connectionString) {
  const rawSsl = (process.env.DB_SSL || '').toString().trim().toLowerCase();
  const rejectUnauthorized =
    (process.env.DB_SSL_REJECT_UNAUTHORIZED || '').toString().trim().toLowerCase() === 'true';

  if (shouldForceSsl(connectionString)) {
    return { rejectUnauthorized: false };
  }
  if (rawSsl === 'true' || rawSsl === '1' || rawSsl === 'require') {
    return { rejectUnauthorized };
  }
  if (rawSsl === 'false' || rawSsl === '0' || rawSsl === 'disable') {
    return false;
  }

  const parsedUrl = parseConnectionUrl(connectionString);
  if (connectionString && !parsedUrl) {
    return { rejectUnauthorized };
  }
  const host = (parsedUrl?.hostname || '').toLowerCase();
  if (host && host !== 'localhost' && host !== '127.0.0.1' && host !== '::1') {
    return { rejectUnauthorized };
  }
  return false;
}

function buildPoolConfig() {
  const connectionString = (process.env.DATABASE_URL || '').toString().trim();
  const baseConfig = {
    max: Number(process.env.DB_POOL_MAX || 15),
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: Number(process.env.DB_CONNECT_TIMEOUT_MS || 8000),
  };

  if (connectionString) {
    const forceSsl = shouldForceSsl(connectionString);
    const ssl = resolveSslConfig(connectionString);
    return {
      ...baseConfig,
      connectionString: forceSsl
        ? removeConnectionStringSslOptions(connectionString)
        : connectionString,
      ...(ssl ? { ssl } : {}),
    };
  }

  const ssl = resolveSslConfig('');
  return {
    ...baseConfig,
    host: process.env.DB_HOST || 'localhost',
    port: Number(process.env.DB_PORT || 5432),
    database: process.env.DB_NAME || 'ccente_salon_db',
    user: process.env.DB_USER || 'postgres',
    password: process.env.DB_PASSWORD || '',
    ...(ssl ? { ssl } : {}),
  };
}

const pool = new Pool(buildPoolConfig());

pool.on('error', (err) => {
  console.error('[PostgreSQL] Error inesperado en pool:', err.message);
});

async function query(text, params) {
  return pool.query(text, params);
}

async function testConnection() {
  const result = await pool.query('SELECT current_database() AS db, NOW() AS now');
  return result.rows[0];
}

module.exports = {
  pool,
  query,
  testConnection,
  buildPoolConfig,
  resolveSslConfig,
};
