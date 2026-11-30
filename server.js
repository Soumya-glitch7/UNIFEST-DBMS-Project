const express = require('express');
const mysql = require('mysql2/promise');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

const dbConfig = process.env.MYSQL_URL || {
  host: process.env.MYSQLHOST || process.env.DB_HOST || 'localhost',
  port: Number(process.env.MYSQLPORT || process.env.DB_PORT || 3306),
  user: process.env.MYSQLUSER || process.env.DB_USER || 'root',
  password: process.env.MYSQLPASSWORD || process.env.DB_PASSWORD || '',
  database: process.env.MYSQLDATABASE || process.env.DB_NAME || 'railway',
  waitForConnections: true,
  connectionLimit: 10
};

const pool = typeof dbConfig === 'string'
  ? mysql.createPool(dbConfig)
  : mysql.createPool(dbConfig);

const db = pool;

app.get('/api/podiums-full', async (req, res) => {
    try {
        const [events] = await db.query(`
            SELECT e.event_id, e.event_name, e.status, e.prize_pool_inr, c.category_name
            FROM events e
            JOIN categories c ON e.category_id = c.category_id
        `);

        const [standings] = await db.query(`
            SELECT s.event_id, s.rank_position AS rank_pos, sq.squad_name, sq.squad_code AS code, 
                   COALESCE(tp.item_name, 'Trophy') AS prize_item, s.cash_reward_inr, 
                   s.points_awarded AS pts
            FROM standings s
            JOIN squads sq ON s.squad_id = sq.squad_id
            LEFT JOIN techprizes tp ON s.prize_id = tp.prize_id
            ORDER BY s.rank_position ASC
        `);

        const [prizes] = await db.query(`
            SELECT prize_id, item_name, brand, estimated_val_inr
            FROM techprizes
            ORDER BY estimated_val_inr DESC
        `);

        const result = events.map(ev => {
            const evPodiums = standings
                .filter(s => s.event_id === ev.event_id)
                .map(s => ({
                    rank: s.rank_pos,
                    squad_name: s.squad_name,
                    code: s.code,
                    reward: `${s.prize_item} + ₹${Number(s.cash_reward_inr).toLocaleString()} Cash`,
                    pts: s.pts
                }));

            const pool = Number(ev.prize_pool_inr || 0);
            const upcomingPrizes = ev.status === 'Upcoming'
                ? [
                    {
                        rank: 1,
                        label: '1st Prize',
                        cash: Math.round(pool * 0.5),
                        tech_item: prizes[0]?.item_name || 'Winner Trophy'
                    },
                    {
                        rank: 2,
                        label: '2nd Prize',
                        cash: Math.round(pool * 0.3),
                        tech_item: prizes[1]?.item_name || 'Runner-Up Trophy'
                    },
                    {
                        rank: 3,
                        label: '3rd Prize',
                        cash: Math.round(pool * 0.2),
                        tech_item: prizes[4]?.item_name || prizes[2]?.item_name || 'Certificate & Trophy'
                    }
                ]
                : [];

            return {
                event_name: ev.event_name,
                category_name: ev.category_name,
                status: ev.status,
                podiums: evPodiums,
                upcoming_prizes: upcomingPrizes
            };
        });

        res.json(result);
    } catch (err) { 
        console.error("Database Error in /api/podiums-full:", err.message);
        res.status(500).json({ error: err.message }); 
    }
});

app.get('/api/standings', async (req, res) => {
    try {
        const [rows] = await db.query(`
            SELECT s.standing_id, e.event_name, s.rank_position, sq.squad_name, sq.squad_code, tp.item_name AS tech_prize, s.cash_reward_inr, s.points_awarded
            FROM standings s
            JOIN events e ON s.event_id = e.event_id
            JOIN squads sq ON s.squad_id = sq.squad_id
            LEFT JOIN techPrizes tp ON s.prize_id = tp.prize_id
            ORDER BY s.points_awarded DESC, s.rank_position ASC
        `);
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.get('/api/events-full', async (req, res) => {
    try {
        const [rows] = await db.query(`
            SELECT e.event_id, e.event_name, e.status, c.category_name, v.venue_name, v.location_details, es.start_time, es.end_time, e.prize_pool_inr
            FROM events e
            JOIN categories c ON e.category_id = c.category_id
            LEFT JOIN eventschedules es ON e.event_id = es.event_id
            LEFT JOIN venues v ON es.venue_id = v.venue_id
        `);
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.get('/api/schedule', async (req, res) => {
    try {
        // Optional query filter support (e.g., /api/schedule?category=Technical)
        const { category } = req.query;
        
        let query = `
            SELECT es.schedule_id, e.event_name, c.category_name, v.venue_name, v.location_details, es.start_time, es.end_time, o.full_name AS organizer_name
            FROM eventschedules es
            JOIN events e ON es.event_id = e.event_id
            JOIN categories c ON e.category_id = c.category_id
            JOIN venues v ON es.venue_id = v.venue_id
            JOIN organizers o ON es.organizer_id = o.organizer_id
        `;
        
        const params = [];
        if (category) {
            query += ` WHERE c.category_name = ?`;
            params.push(category);
        }

        // Essential: Sort chronologically throughout the single day
        query += ` ORDER BY es.start_time ASC`;

        const [rows] = await db.query(query, params);
        res.json(rows);
    } catch (err) { 
        res.status(500).json({ error: err.message }); 
    }
});

app.get('/api/sponsors', async (req, res) => {
    try {
        const [rows] = await db.query('SELECT * FROM sponsors ORDER BY contribution_amount DESC');
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.get('/api/squads', async (req, res) => {
    try {
        const userEmail = (req.query.email || '').trim().toLowerCase();
        const userName = (req.query.name || '').trim().toLowerCase();
        const userPhone = (req.query.phone || '').trim();

        const [rows] = await db.query(
            `SELECT sq.squad_id, sq.squad_code, sq.squad_name, sq.college_name, sq.created_by_email,
                    COUNT(p.participant_id) AS member_count,
                    GROUP_CONCAT(p.full_name SEPARATOR ', ') AS members,
                    MAX(CASE WHEN p.is_leader = 1 THEN p.full_name END) AS leader_name,
                    MAX(CASE WHEN p.is_leader = 1 THEN p.college_email END) AS leader_email,
                    MAX(CASE WHEN p.is_leader = 1 THEN p.phone END) AS leader_phone,
                    MAX(CASE
                        WHEN (? <> '' AND LOWER(TRIM(sq.created_by_email)) = ?)
                          OR (? <> '' AND ? <> '' AND ? <> ''
                              AND LOWER(TRIM(p.full_name)) = ?
                              AND LOWER(TRIM(p.college_email)) = ?
                              AND TRIM(p.phone) = ?)
                        THEN 1 ELSE 0
                    END) AS is_my_team
             FROM squads sq
             LEFT JOIN participants p ON sq.squad_id = p.squad_id
             GROUP BY sq.squad_id
             ORDER BY is_my_team DESC, sq.squad_id ASC`,
            [
                userEmail, userEmail,
                userName, userEmail, userPhone,
                userName, userEmail, userPhone
            ]
        );
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post('/api/squads', async (req, res) => {
    const { squadName, collegeName, creatorEmail, members } = req.body;

    if (!squadName || !squadName.trim()) {
        return res.status(400).json({ error: "Squad name is required." });
    }
    if (!members || members.length !== 4) {
        return res.status(400).json({ error: "Squad must contain exactly 4 members." });
    }

    const cleanCreatorEmail = (creatorEmail || '').trim().toLowerCase();

    const conn = await db.getConnection();
    try {
        await conn.beginTransaction();

        if (cleanCreatorEmail) {
            const [existing] = await conn.query(
                `SELECT sq.squad_id, sq.squad_code, sq.squad_name
                 FROM squads sq
                 LEFT JOIN participants p ON sq.squad_id = p.squad_id
                 WHERE LOWER(sq.created_by_email) = ? OR LOWER(p.college_email) = ?
                 LIMIT 1`,
                [cleanCreatorEmail, cleanCreatorEmail]
            );
            if (existing.length > 0) {
                await conn.rollback();
                return res.status(409).json({
                    error: `You already have a squad (${existing[0].squad_name} • ${existing[0].squad_code}). Log in with a different user to register another squad.`
                });
            }
        }

        const squadCode = 'TEAM-' + Math.floor(1000 + Math.random() * 9000);
        const cleanCollege = collegeName && collegeName.trim() ? collegeName.trim() : null;

        const [squadRes] = await conn.query(
            'INSERT INTO squads (squad_code, squad_name, college_name, created_by_email) VALUES (?, ?, ?, ?)',
            [squadCode, squadName.trim(), cleanCollege, cleanCreatorEmail || null]
        );
        const squadId = squadRes.insertId;

        for (let i = 0; i < members.length; i++) {
            const m = members[i];
            await conn.query(
                'INSERT INTO participants (squad_id, full_name, college_email, phone, is_leader) VALUES (?, ?, ?, ?, ?)',
                [
                    squadId,
                    (m.name || '').trim(),
                    (m.email || '').trim().toLowerCase(),
                    (m.phone || '').trim(),
                    i === 0
                ]
            );
        }

        await conn.commit();
        res.status(201).json({
            message: "Squad registered",
            squadCode,
            squadId,
            collegeName: cleanCollege
        });
    } catch (err) {
        await conn.rollback();
        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(409).json({ error: "A participant with that email or squad code already exists." });
        }
        res.status(500).json({ error: err.message });
    } finally {
        conn.release();
    }
});

app.delete('/api/squads/:squadId', async (req, res) => {
    const { squadId } = req.params;
    const userName = (req.body?.name || req.query?.name || '').trim().toLowerCase();
    const userEmail = (req.body?.email || req.query?.email || '').trim().toLowerCase();
    const userPhone = (req.body?.phone || req.query?.phone || '').trim();

    if (!userName || !userEmail || !userPhone) {
        return res.status(400).json({ error: "Logged-in leader name, email, and phone are required to disband a squad." });
    }

    try {
        const [leaderMatch] = await db.query(
            `SELECT sq.squad_id, sq.squad_name, sq.squad_code
             FROM squads sq
             JOIN participants p ON sq.squad_id = p.squad_id
             WHERE sq.squad_id = ?
               AND p.is_leader = 1
               AND LOWER(TRIM(p.full_name)) = ?
               AND LOWER(TRIM(p.college_email)) = ?
               AND TRIM(p.phone) = ?
             LIMIT 1`,
            [squadId, userName, userEmail, userPhone]
        );

        if (leaderMatch.length === 0) {
            return res.status(403).json({ error: "Only the Team Leader can disband this squad." });
        }

        await db.query('DELETE FROM squads WHERE squad_id = ?', [squadId]);

        res.json({
            message: `Squad ${leaderMatch[0].squad_name} (${leaderMatch[0].squad_code}) has been disbanded.`
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Register an existing squad (by squad_code) into an event
app.post('/api/registrations', async (req, res) => {
    const { eventId, squadCode, leaderName, leaderEmail, leaderPhone } = req.body;

    if (!eventId || !squadCode) {
        return res.status(400).json({ error: "Event and Team Code are required." });
    }

    const cleanName = (leaderName || '').trim().toLowerCase();
    const cleanEmail = (leaderEmail || '').trim().toLowerCase();
    const cleanPhone = (leaderPhone || '').trim();

    if (!cleanName || !cleanEmail || !cleanPhone) {
        return res.status(403).json({ error: "Only the Team Leader can register a squad for an event. Please log in with the Team Leader's account." });
    }

    try {
        const [squads] = await db.query(
            `SELECT sq.squad_id, sq.squad_name, sq.squad_code
             FROM squads sq
             JOIN participants p ON sq.squad_id = p.squad_id
             WHERE sq.squad_code = ?
               AND p.is_leader = 1
               AND LOWER(TRIM(p.full_name)) = ?
               AND LOWER(TRIM(p.college_email)) = ?
               AND TRIM(p.phone) = ?
             LIMIT 1`,
            [squadCode.trim().toUpperCase(), cleanName, cleanEmail, cleanPhone]
        );

        if (squads.length === 0) {
            return res.status(403).json({
                error: "Only the Team Leader of this squad can register it for events."
            });
        }

        const squad = squads[0];

        const [events] = await db.query(
            'SELECT event_id, event_name, max_squads FROM events WHERE event_id = ?',
            [eventId]
        );
        if (events.length === 0) {
            return res.status(404).json({ error: "Event not found." });
        }

        const [[countRow]] = await db.query(
            "SELECT COUNT(*) AS registered_count FROM registrations WHERE event_id = ? AND status = 'Confirmed'",
            [eventId]
        );
        if (countRow.registered_count >= events[0].max_squads) {
            return res.status(409).json({ error: "Event has reached maximum squad capacity." });
        }

        await db.query(
            "INSERT INTO registrations (event_id, squad_id, status) VALUES (?, ?, 'Confirmed')",
            [eventId, squad.squad_id]
        );

        res.status(201).json({
            message: `${squad.squad_name} (${squad.squad_code}) registered for ${events[0].event_name}!`
        });
    } catch (err) {
        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(409).json({ error: "This squad is already registered for this event." });
        }
        res.status(500).json({ error: err.message });
    }
});

// Get registration count and registered squads for a single event

app.get('/api/events/:eventId/registrations', async (req, res) => {
    const { eventId } = req.params;
    try {
        const [[eventRow]] = await db.query(
            'SELECT event_id, event_name, max_squads FROM events WHERE event_id = ?',
            [eventId]
        );
        if (!eventRow) {
            return res.status(404).json({ error: 'Event not found' });
        }

        const [squads] = await db.query(
            `SELECT s.squad_id, s.squad_code, s.squad_name, r.registration_date
             FROM registrations r
             JOIN squads s ON r.squad_id = s.squad_id
             WHERE r.event_id = ? AND r.status = 'Confirmed'
             ORDER BY r.registration_date ASC`,
            [eventId]
        );

        res.json({
            event_id: eventRow.event_id,
            event_name: eventRow.event_name,
            registered_count: squads.length,
            max_squads: eventRow.max_squads || 32,
            squads
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Get all events a specific squad has registered for
app.get('/api/squads/:squadId/events', async (req, res) => {
    try {
        const { squadId } = req.params;
        const [rows] = await db.query(`
            SELECT r.registration_id, r.status, r.registration_date,
                   e.event_id, e.event_name, e.status AS event_status, c.category_name
            FROM registrations r
            JOIN events e ON r.event_id = e.event_id
            JOIN categories c ON e.category_id = c.category_id
            WHERE r.squad_id = ?
            ORDER BY r.registration_date DESC
        `, [squadId]);

        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

const GMAIL_REGEX = /^[a-z0-9._%+-]+@gmail\.com$/i;

// Create or update user on login (@gmail.com only)
app.post('/api/users/login', async (req, res) => {
    const { fullName, collegeName, email, phone } = req.body;

    if (!fullName || !collegeName || !email || !phone) {
        return res.status(400).json({ error: 'Name, college, email, and phone number are all required.' });
    }

    const cleanEmail = email.trim().toLowerCase();
    if (!GMAIL_REGEX.test(cleanEmail)) {
        return res.status(400).json({ error: 'Only @gmail.com email addresses are allowed to log in.' });
    }

    try {
        await db.query(
            `INSERT INTO users (full_name, college_name, email, phone)
             VALUES (?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE
                full_name = VALUES(full_name),
                college_name = VALUES(college_name),
                phone = VALUES(phone),
                last_login = CURRENT_TIMESTAMP`,
            [fullName.trim(), collegeName.trim(), cleanEmail, phone.trim()]
        );

        const [[user]] = await db.query(
            'SELECT user_id, full_name, college_name, email, phone, last_login FROM users WHERE email = ?',
            [cleanEmail]
        );

        res.status(200).json({ message: 'Login successful', user });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Fetch logged-in users
app.get('/api/users', async (req, res) => {
    try {
        const [rows] = await db.query('SELECT * FROM users ORDER BY last_login DESC');
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
const PORT = process.env.PORT || 5000;
app.listen(PORT, () => console.log(`UNIFEST Server running on port ${PORT}`));
