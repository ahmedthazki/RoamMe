const jwt = require('jsonwebtoken');
const Customer = require('../models/Customer');

module.exports = async (req, res, next) => {
  try {
    const header = req.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      return res.status(401).json({ success: false, message: 'Customer token required.' });
    }
    if (!process.env.JWT_SECRET) {
      return res.status(500).json({ success: false, message: 'JWT configuration is missing.' });
    }
    const decoded = jwt.verify(header.slice(7), process.env.JWT_SECRET);
    if (decoded.role !== 'customer' || !decoded.id) {
      return res.status(403).json({ success: false, message: 'Customer access only.' });
    }
    const customer = await Customer.findById(decoded.id);
    if (!customer || customer.status !== 'active') {
      return res.status(401).json({ success: false, message: 'Customer account is unavailable.' });
    }
    req.customer = customer;
    next();
  } catch (error) {
    return res.status(401).json({ success: false, message: 'Invalid or expired customer token.' });
  }
};
