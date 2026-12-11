const { Pool } = require('pg');
require('dotenv').config();

function resolveSslConfig(connectionString) {
  const rawSsl = (process.env.DB_SSL || '').toString().trim().toLowerCase();
  const rejectUnauthorized =
    (process.env.DB_SSL_REJECT_UNAUTHORIZED || '').toString().trim().toLowerCase() === 'true';

  if (rawSsl === 'true' || rawSsl === '1' || rawSsl === 'require') {
    return { rejectUnauthorized };
  }
  if (rawSsl === 'false' || rawSsl === '0' || rawSsl === 'disable') {
    return false;
  }

  if (connectionString) {
    try {
      const parsed = new URL(connectionString);
      const host = (parsed.hostname || '').toLowerCase();
      if (host && host !== 'localhost' && host !== '127.0.0.1') {
        return { rejectUnauthorized };
      }
    } catch (_) {
      return { rejectUnauthorized };
    }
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
    const ssl = resolveSslConfig(connectionString);
    return {
      ...baseConfig,
      connectionString,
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
