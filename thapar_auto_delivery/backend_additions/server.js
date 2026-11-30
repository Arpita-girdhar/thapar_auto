const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');
const multer = require('multer');
const { v4: uuid } = require('uuid');
const db = require('./db');

const {
  requestBooking,
  completeTrip,
  confirmPayment,
  getAvailability,
  queuePosition,
} = require('./matching');

const app = express();

// Enable CORS for Flutter Web
app.use(cors());
app.use(express.json());

// --- File uploads (driver QR codes) ---

const uploadsDir = path.join(__dirname, 'uploads');
if (!fs.existsSync(uploadsDir)) fs.mkdirSync(uploadsDir);

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadsDir),
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname) || '.jpg';
    cb(null, `${uuid()}${ext}`);
  },
});
const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB cap
});

// Serve uploaded QR images at e.g. http://<host>/uploads/<filename>
app.use('/uploads', express.static(uploadsDir));

// --- Setup / seed helpers (for demo/testing) ---

app.get('/locations', (req, res) => {
  res.json(db.prepare('SELECT * FROM locations WHERE active = 1 ORDER BY stop_order').all());
});

app.post('/drivers', upload.single('qr_code'), (req, res) => {
  const { name, phone, vehicle_number } = req.body;
  const capacity = parseInt(req.body.capacity, 10);

  if (![4, 5, 7].includes(capacity)) {
    return res.status(400).json({ error: 'capacity must be 4, 5, or 7' });
  }
  if (!name || !phone) {
    return res.status(400).json({ error: 'name and phone are required' });
  }
  if (!req.file) {
    return res.status(400).json({ error: 'A UPI QR code image is required' });
  }

  const id = uuid();
  const qrCodeUrl = `/uploads/${req.file.filename}`;

  db.prepare(
    `INSERT INTO drivers (id, name, phone, capacity, vehicle_number, qr_code_url)
     VALUES (?, ?, ?, ?, ?, ?)`
  ).run(id, name, phone, capacity, vehicle_number || null, qrCodeUrl);

  const autoId = uuid();

  db.prepare(`
    INSERT INTO autos (id, driver_id, capacity, status, seats_booked, queued_at)
    VALUES (?, ?, ?, 'idle', 0, ?)
  `).run(autoId, id, capacity, Date.now());

  res.json({
    driver: { id, name, phone, capacity, vehicle_number: vehicle_number || null, qr_code_url: qrCodeUrl },
    auto_id: autoId,
  });
});

app.get('/drivers/:id', (req, res) => {
  const driver = db.prepare('SELECT * FROM drivers WHERE id = ?').get(req.params.id);
  if (!driver) {
    return res.status(404).json({ error: 'Driver not found' });
  }
  res.json(driver);
});

app.post('/students', (req, res) => {
  const { name, email } = req.body;

  if (!email || !email.endsWith('@thapar.edu')) {
    return res.status(403).json({
      error: 'Only @thapar.edu emails are allowed',
    });
  }

  // Get-or-create by email so a student keeps the SAME id on every login.
  // (Previously each login created a brand-new student, which would have
  // made ride history impossible.)
  const existing = db.prepare('SELECT * FROM students WHERE email = ?').get(email);
  if (existing) {
    return res.json({ id: existing.id, name: existing.name, email: existing.email });
  }

  const id = uuid();
  db.prepare('INSERT INTO students (id, name, email) VALUES (?, ?, ?)').run(id, name, email);
  res.json({ id, name, email });
});

// --- Core booking flow ---

app.get('/availability', (req, res) => {
  const { pickup_id, drop_id, seats } = req.query;
  const seatCount = parseInt(seats, 10) || 1;

  try {
    const result = getAvailability({
      pickupId: pickup_id,
      dropId: drop_id,
      seats: seatCount,
    });

    res.json(result);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.post('/bookings', (req, res) => {
  const { student_id, pickup_id, drop_id, seats } = req.body;

  try {
    const result = requestBooking({
      studentId: student_id,
      pickupId: pickup_id,
      dropId: drop_id,
      seats,
    });

    res.json(result);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.post('/bookings/:id/pay', (req, res) => {
  const booking = confirmPayment(req.params.id);
  res.json(booking);
});

app.get('/bookings/:id', (req, res) => {
  const booking = db
    .prepare('SELECT * FROM bookings WHERE id = ?')
    .get(req.params.id);

  if (!booking) {
    return res.status(404).json({ error: 'Booking not found' });
  }

  res.json(booking);
});

app.get('/students/:id/bookings', (req, res) => {
  res.json(
    db
      .prepare(`
        SELECT b.*,
               pl.name AS pickup_name,
               dl.name AS drop_name,
               d.name  AS driver_name,
               d.vehicle_number AS vehicle_number
        FROM bookings b
        LEFT JOIN locations pl ON pl.id = b.pickup_id
        LEFT JOIN locations dl ON dl.id = b.drop_id
        LEFT JOIN autos a ON a.id = b.auto_id
        LEFT JOIN drivers d ON d.id = a.driver_id
        WHERE b.student_id = ?
        ORDER BY b.created_at DESC
      `)
      .all(req.params.id)
  );
});

app.post('/autos/:id/complete-trip', (req, res) => {
  const auto = completeTrip(req.params.id);
  res.json(auto);
});

// --- Visibility endpoints ---

app.get('/autos', (req, res) => {
  res.json(db.prepare('SELECT * FROM autos').all());
});

app.get('/autos/:id', (req, res) => {
  const auto = db
    .prepare('SELECT * FROM autos WHERE id = ?')
    .get(req.params.id);

  if (!auto) {
    return res.status(404).json({ error: 'Auto not found' });
  }

  res.json(auto);
});

app.get('/autos/:id/bookings', (req, res) => {
  res.json(
    db.prepare(`
      SELECT b.*, s.name AS student_name, s.email AS student_email,
             pl.name AS pickup_name, dl.name AS drop_name
      FROM bookings b
      JOIN students s ON s.id = b.student_id
      LEFT JOIN locations pl ON pl.id = b.pickup_id
      LEFT JOIN locations dl ON dl.id = b.drop_id
      WHERE b.auto_id = ?
      ORDER BY b.created_at ASC
    `).all(req.params.id)
  );
});

app.get('/autos/:id/queue-position', (req, res) => {
  res.json({
    position: queuePosition(req.params.id),
  });
});

app.get('/queue', (req, res) => {
  res.json(
    db.prepare(`
      SELECT id, driver_id, capacity
      FROM autos
      WHERE status = 'idle'
      ORDER BY queued_at ASC
    `).all()
  );
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
  console.log(
    `Thapar auto-booking prototype API running on port ${PORT}`
  );
});