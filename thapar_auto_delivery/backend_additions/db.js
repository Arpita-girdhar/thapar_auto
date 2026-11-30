const Database = require('better-sqlite3');
const path = require('path');

const db = new Database(path.join(__dirname, 'thapar_auto.db'));

db.pragma('journal_mode = WAL');

db.exec(`
  CREATE TABLE IF NOT EXISTS locations (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    stop_order INTEGER NOT NULL
  );

  CREATE TABLE IF NOT EXISTS students (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT NOT NULL
  );

  CREATE TABLE IF NOT EXISTS drivers (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT,
    capacity INTEGER NOT NULL,
    vehicle_number TEXT,
    qr_code_url TEXT
  );

  CREATE TABLE IF NOT EXISTS autos (
    id TEXT PRIMARY KEY,
    driver_id TEXT NOT NULL,
    capacity INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'idle',       -- 'idle' | 'enroute'
    seats_booked INTEGER NOT NULL DEFAULT 0,
    direction TEXT,                             -- 'FORWARD' | 'BACKWARD'
    start_stop_order INTEGER,
    current_stop_order INTEGER,
    end_stop_order INTEGER,
    queued_at INTEGER,
    FOREIGN KEY (driver_id) REFERENCES drivers(id)
  );

  CREATE TABLE IF NOT EXISTS bookings (
    id TEXT PRIMARY KEY,
    student_id TEXT NOT NULL,
    auto_id TEXT NOT NULL,
    pickup_id TEXT NOT NULL,
    drop_id TEXT NOT NULL,
    seats INTEGER NOT NULL,
    fare INTEGER NOT NULL,
    payment_status TEXT NOT NULL DEFAULT 'PENDING',
    created_at INTEGER NOT NULL,
    FOREIGN KEY (student_id) REFERENCES students(id),
    FOREIGN KEY (auto_id) REFERENCES autos(id),
    FOREIGN KEY (pickup_id) REFERENCES locations(id),
    FOREIGN KEY (drop_id) REFERENCES locations(id)
  );
`);

// --- Campus stops ---------------------------------------------------------
// stop_order is the position along the campus route. Pooling logic uses it to
// decide direction and whether a stop is "ahead" of a moving auto, so keep it
// in the real physical order of the route. Edit this array to re-order stops;
// the app picks up changes the next time the server starts.
try {
  db.exec('ALTER TABLE locations ADD COLUMN active INTEGER NOT NULL DEFAULT 1');
} catch (_) {
  // column already exists
}

const HOSTEL_LETTERS = 'ABCDEFGHIJKLMNO'.split('');

const STOPS = [
  ['loc-main-gate', 'Main Gate'],
  ['loc-library', 'Library'],
  ['loc-cos', 'COS'],
  ['loc-frf', 'FRF'],
  ['loc-frg', 'FRG'],
  ...HOSTEL_LETTERS.map((l) => [`loc-hostel-${l.toLowerCase()}`, `Hostel ${l}`]),
];

const upsertStop = db.prepare(`
  INSERT INTO locations (id, name, stop_order, active) VALUES (?, ?, ?, 1)
  ON CONFLICT(id) DO UPDATE SET name = excluded.name, stop_order = excluded.stop_order, active = 1
`);
const syncStops = db.transaction(() => {
  STOPS.forEach(([id, name], i) => upsertStop.run(id, name, i + 1));
  // Retire old stops that are no longer in the list (kept in the table so
  // past bookings in History can still show their names).
  const keep = STOPS.map((s) => s[0]);
  const marks = keep.map(() => '?').join(',');
  db.prepare(`UPDATE locations SET active = 0 WHERE id NOT IN (${marks})`).run(...keep);
});
syncStops();
console.log(`Campus stops synced (${STOPS.length} active).`);

module.exports = db;
 