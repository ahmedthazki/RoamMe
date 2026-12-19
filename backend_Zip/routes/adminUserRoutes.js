const express = require('express');
const mongoose = require('mongoose');
const Customer = require('../models/Customer');
const adminAuth = require('../middleware/adminAuth');
const router = express.Router();
router.use(adminAuth);
const safe = c => ({ id: c._id, name: c.name, email: c.email, phone: c.phone, status: c.status, createdAt: c.createdAt, updatedAt: c.updatedAt });

router.get('/', async (req, res) => {
  try {
    const page = Math.max(parseInt(req.query.page || '1', 10), 1);
    const limit = Math.min(Math.max(parseInt(req.query.limit || '20', 10), 1), 100);
    const filter = {};
    if (['active', 'inactive'].includes(req.query.status)) filter.status = req.query.status;
    if (typeof req.query.search === 'string' && req.query.search.trim()) {
      const term = req.query.search.trim().replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      filter.$or = [{ name: { $regex: term, $options: 'i' } }, { email: { $regex: term, $options: 'i' } }, { phone: { $regex: term, $options: 'i' } }];
    }
    const [users, total] = await Promise.all([
      Customer.find(filter).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit),
      Customer.countDocuments(filter)
    ]);
    res.json({ success: true, count: users.length, total, page, pages: Math.ceil(total / limit), data: users.map(safe) });
  } catch (error) { res.status(500).json({ success: false, message: 'Unable to retrieve users.' }); }
});

router.get('/:id', async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ success: false, message: 'Invalid user ID.' });
  const user = await Customer.findById(req.params.id);
  if (!user) return res.status(404).json({ success: false, message: 'User not found.' });
  res.json({ success: true, data: safe(user) });
});

router.put('/:id', async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ success: false, message: 'Invalid user ID.' });
  const updates = {};
  for (const key of ['name', 'email', 'phone']) if (req.body[key] !== undefined) updates[key] = typeof req.body[key] === 'string' ? req.body[key].trim() : req.body[key];
  if (req.body.email !== undefined) updates.email = String(req.body.email).trim().toLowerCase();
  if (req.body.status !== undefined) {
    if (!['active', 'inactive'].includes(req.body.status)) return res.status(400).json({ success: false, message: 'Status must be active or inactive.' });
    updates.status = req.body.status;
  }
  if (!Object.keys(updates).length) return res.status(400).json({ success: false, message: 'No valid fields supplied.' });
  try {
    const user = await Customer.findByIdAndUpdate(req.params.id, { $set: updates }, { new: true, runValidators: true });
    if (!user) return res.status(404).json({ success: false, message: 'User not found.' });
    res.json({ success: true, message: 'User updated successfully.', data: safe(user) });
  } catch (error) {
    if (error.code === 11000) return res.status(409).json({ success: false, message: 'Email is already in use.' });
    res.status(400).json({ success: false, message: error.message });
  }
});

router.patch('/:id/status', async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ success: false, message: 'Invalid user ID.' });
  if (!['active', 'inactive'].includes(req.body.status)) return res.status(400).json({ success: false, message: 'Status must be active or inactive.' });
  const user = await Customer.findByIdAndUpdate(req.params.id, { status: req.body.status }, { new: true, runValidators: true });
  if (!user) return res.status(404).json({ success: false, message: 'User not found.' });
  res.json({ success: true, message: 'User status updated.', data: safe(user) });
});

router.delete('/:id', async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ success: false, message: 'Invalid user ID.' });
  const user = await Customer.findByIdAndDelete(req.params.id);
  if (!user) return res.status(404).json({ success: false, message: 'User not found.' });
  res.json({ success: true, message: 'User deleted successfully.' });
});
module.exports = router;
