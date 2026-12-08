const sql = require('mssql');

let connection;

async function pool() {
    if (!connection) {
        const { DB_SERVER, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD, DB_TRUST_CERT } = process.env;
        if (!DB_SERVER || !DB_NAME || !DB_USER || !DB_PASSWORD) {
            throw new Error('Cần cấu hình DB_SERVER, DB_NAME, DB_USER và DB_PASSWORD.');
        }

        const pool = new sql.ConnectionPool({
            server: DB_SERVER,
            port: Number(DB_PORT || 1433),
            database: DB_NAME,
            user: DB_USER,
            password: DB_PASSWORD,
            options: {
                encrypt: true,
                trustServerCertificate: DB_TRUST_CERT === 'true',
                useUTC: true
            }
        });
        pool.on('error', error => console.error('SQL Server pool:', error.message));
        connection = pool.connect().catch(error => {
            connection = undefined;
            throw error;
        });
    }

    return connection;
}

async function request() {
    return (await pool()).request();
}

module.exports = { request, pool };
