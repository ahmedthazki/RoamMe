const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const Customer = require('../models/Customer');
const customerAuth = require('../middleware/customerAuth');
const router = express.Router();

const publicCustomer = customer => ({
  id: customer._id,
  name: customer.name,
  email: customer.email,
  phone: customer.phone,
  status: customer.status,
  createdAt: customer.createdAt
});

router.post('/register', async (req, res) => {
  try {
    const { name, email, phone, password } = req.body || {};
    if (![name, email, phone, password].every(v => typeof v === 'string' && v.trim())) {
      return res.status(400).json({ success: false, message: 'Name, email, phone and password are required.' });
    }
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email.trim())) {
      return res.status(400).json({ success: false, message: 'Enter a valid email address.' });
    }
    if (password.length < 6) {
      return res.status(400).json({ success: false, message: 'Password must be at least 6 characters.' });
    }
    const normalizedEmail = email.trim().toLowerCase();
    if (await Customer.exists({ email: normalizedEmail })) {
      return res.status(409).json({ success: false, message: 'An account with this email already exists.' });
    }
    const hashedPassword = await bcrypt.hash(password, 12);
    const customer = await Customer.create({ name: name.trim(), email: normalizedEmail, phone: phone.trim(), password: hashedPassword });
    return res.status(201).json({ success: true, message: 'Account created successfully. Please login.', data: publicCustomer(customer) });
  } catch (error) {
    if (error.code === 11000) return res.status(409).json({ success: false, message: 'Email is already registered.' });
    console.error('Customer registration error:', error);
    return res.status(500).json({ success: false, message: 'Unable to create account.' });
  }
});

router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body || {};
    if (typeof email !== 'string' || typeof password !== 'string' || !email.trim() || !password) {
      return res.status(400).json({ success: false, message: 'Email and password are required.' });
    }
    const customer = await Customer.findOne({ email: email.trim().toLowerCase() }).select('+password');
    if (!customer || !(await bcrypt.compare(password, customer.password))) {
      return res.status(401).json({ success: false, message: 'Invalid email or password.' });
    }
    if (customer.status !== 'active') {
      return res.status(403).json({ success: false, message: 'Your account is inactive. Contact support.' });
    }
    if (!process.env.JWT_SECRET) return res.status(500).json({ success: false, message: 'JWT configuration is missing.' });
    const token = jwt.sign({ id: customer._id, role: 'customer' }, process.env.JWT_SECRET, { expiresIn: '7d' });
    return res.status(200).json({ success: true, message: 'Login successful.', token, data: publicCustomer(customer) });
  } catch (error) {
    console.error('Customer login error:', error);
    return res.status(500).json({ success: false, message: 'Unable to login.' });
  }
});

router.get('/me', customerAuth, (req, res) => res.json({ success: true, data: publicCustomer(req.customer) }));

router.put('/me', customerAuth, async (req, res) => {
  try {
    const { name, email, phone } = req.body || {};
    const updates = {};
    if (name !== undefined) {
      if (typeof name !== 'string' || !name.trim()) return res.status(400).json({ success: false, message: 'Name cannot be empty.' });
      updates.name = name.trim();
    }
    if (email !== undefined) {
      if (typeof email !== 'string' || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email.trim())) return res.status(400).json({ success: false, message: 'Enter a valid email.' });
      updates.email = email.trim().toLowerCase();
    }
    if (phone !== undefined) {
      if (typeof phone !== 'string' || !phone.trim()) return res.status(400).json({ success: false, message: 'Phone cannot be empty.' });
      updates.phone = phone.trim();
    }
    const customer = await Customer.findByIdAndUpdate(req.customer._id, { $set: updates }, { new: true, runValidators: true });
    return res.json({ success: true, message: 'Profile updated successfully.', data: publicCustomer(customer) });
  } catch (error) {
    if (error.code === 11000) return res.status(409).json({ success: false, message: 'Email is already in use.' });
    return res.status(400).json({ success: false, message: error.message });
  }
});

module.exports = router;
