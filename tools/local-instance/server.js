/*
 * A dependency free stand-in for the restful-booker service.
 *
 * The public deployment (https://restful-booker.herokuapp.com) answers 403 for
 * booking updates and deletes, so the @env=local scenarios of the suite need
 * an instance that supports the full CRUD lifecycle. This script implements the
 * HTTP contract of the reference implementation
 * (github.com/mwinteringham/restful-booker) with nothing but the Node standard
 * library, so that the local environment can be started without Docker, npm
 * install or a database.
 *
 *   node tools/local-instance/server.js      # listens on http://localhost:3002
 *   mvn test -Dkarate.env=local
 *
 * The real reference implementation can be used instead, it only needs to
 * listen on the same port:
 *
 *   git clone https://github.com/mwinteringham/restful-booker.git
 *   cd restful-booker && npm install && PORT=3002 npm start
 *
 * The implemented contract:
 *   GET    /ping            -> 201
 *   POST   /auth            -> 200 {"token":"..."} | 200 {"reason":"Bad credentials"}
 *   GET    /booking         -> 200 [{"bookingid":1}, ...]
 *   GET    /booking/{id}    -> 200 <booking> | 404 "Not Found"
 *   POST   /booking         -> 200 {"bookingid":1,"booking":{...}} | 500 "Internal Server Error"
 *   PUT    /booking/{id}    -> 200 <booking> | 400 | 403 | 405  (token required)
 *   DELETE /booking/{id}    -> 201 | 403 | 405                   (token required)
 */

const http = require('http');

const PORT = process.env.PORT || 3002;

const bookings = new Map();
const tokens = new Set();
let counter = 0;

// validate.js "presence" only rejects undefined, null and empty strings,
// false and 0 are present values
const present = value => value !== undefined && value !== null && value !== '';

function formatDate(value) {
    const date = new Date(value);
    if (isNaN(date.getTime())) {
        throw new Error('Invalid Date');
    }
    return date.toISOString().slice(0, 10);
}

function toBooking(raw) {
    return {
        firstname: raw.firstname,
        lastname: raw.lastname,
        totalprice: parseInt(raw.totalprice),
        depositpaid: Boolean(raw.depositpaid),
        bookingdates: {
            checkin: formatDate(raw.bookingdates.checkin),
            checkout: formatDate(raw.bookingdates.checkout)
        }
    };
}

function isValid(payload) {
    if (!payload || typeof payload !== 'object') {
        return false;
    }
    const required = ['firstname', 'lastname', 'totalprice', 'depositpaid'];
    if (required.some(key => !present(payload[key]))) {
        return false;
    }
    const dates = payload.bookingdates;
    return !!dates && present(dates.checkin) && present(dates.checkout);
}

function send(res, status, body, asJson) {
    if (body === undefined) {
        res.writeHead(status);
        res.end();
        return;
    }
    const payload = asJson ? JSON.stringify(body) : String(body);
    res.writeHead(status, {
        'Content-Type': asJson ? 'application/json' : 'text/plain'
    });
    res.end(payload);
}

function isAuthorized(req) {
    const cookie = req.headers.cookie || '';
    const match = /token=([^;]+)/.exec(cookie);
    return (match && tokens.has(match[1]))
        || req.headers.authorization === 'Basic YWRtaW46cGFzc3dvcmQxMjM=';
}

const server = http.createServer((req, res) => {
    const path = new URL(req.url, 'http://localhost').pathname;
    const chunks = [];

    req.on('data', chunk => chunks.push(chunk));
    req.on('end', () => {
        const raw = Buffer.concat(chunks).toString('utf8');
        let body = {};
        if (raw) {
            try {
                body = JSON.parse(raw);
            } catch (e) {
                body = {};
            }
        }

        if (req.method === 'GET' && path === '/ping') {
            return send(res, 201);
        }

        if (req.method === 'POST' && path === '/auth') {
            if (body.username === 'admin' && body.password === 'password123') {
                const token = Math.random().toString(16).slice(2, 15);
                tokens.add(token);
                return send(res, 200, { token }, true);
            }
            return send(res, 200, { reason: 'Bad credentials' }, true);
        }

        if (req.method === 'GET' && path === '/booking') {
            const ids = [...bookings.values()].map(booking => ({ bookingid: booking.bookingid }));
            return send(res, 200, ids, true);
        }

        if (req.method === 'POST' && path === '/booking') {
            if (!isValid(body)) {
                return send(res, 500, 'Internal Server Error');
            }
            counter += 1;
            const record = Object.assign({}, body, { bookingid: counter });
            bookings.set(counter, record);
            try {
                return send(res, 200, { bookingid: counter, booking: toBooking(record) }, true);
            } catch (e) {
                return send(res, 200, e.message);
            }
        }

        const idMatch = /^\/booking\/(\d+)$/.exec(path);
        if (idMatch) {
            const id = parseInt(idMatch[1], 10);

            if (req.method === 'GET') {
                const record = bookings.get(id);
                if (!record) {
                    return send(res, 404, 'Not Found');
                }
                try {
                    return send(res, 200, toBooking(record), true);
                } catch (e) {
                    return send(res, 200, e.message);
                }
            }

            if (req.method === 'PUT') {
                if (!isAuthorized(req)) {
                    return send(res, 403, 'Forbidden');
                }
                if (!isValid(body)) {
                    return send(res, 400, 'Bad Request');
                }
                const record = bookings.get(id);
                if (!record) {
                    return send(res, 405, 'Method Not Allowed');
                }
                Object.assign(record, body);
                return send(res, 200, toBooking(record), true);
            }

            if (req.method === 'DELETE') {
                if (!isAuthorized(req)) {
                    return send(res, 403, 'Forbidden');
                }
                if (!bookings.has(id)) {
                    return send(res, 405, 'Method Not Allowed');
                }
                bookings.delete(id);
                return send(res, 201);
            }
        }

        send(res, 404, 'Not Found');
    });
});

server.listen(PORT, () => {
    console.log('restful-booker local instance listening on http://localhost:' + PORT);
});
