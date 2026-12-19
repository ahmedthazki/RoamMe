
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const dns = require('dns');

dns.setServers(['1.1.1.1', '8.8.8.8']);

require('dotenv').config();

const Admin = require('../models/Admin');

async function createAdmin() {
    try {
        await mongoose.connect(process.env.MONGO_URI);

        console.log('MongoDB Connected');

        const { ADMIN_NAME, ADMIN_EMAIL, ADMIN_PASSWORD } = process.env;

        if (!ADMIN_NAME || !ADMIN_EMAIL || !ADMIN_PASSWORD) {
            throw new Error('Admin environment variables are missing');
        }

        if (ADMIN_PASSWORD.length < 12) {
            throw new Error('Admin password must contain at least 12 characters');
        }

        const existingAdmin = await Admin.findOne({
            email: ADMIN_EMAIL.trim().toLowerCase()
        });

        if (existingAdmin) {
            console.log('Admin account already exists');
            return;
        }

        const hashedPassword = await bcrypt.hash(ADMIN_PASSWORD, 12);

        const admin = new Admin({
            name: ADMIN_NAME,
            email: ADMIN_EMAIL,
            password: hashedPassword,
            role: 'admin'
        });

        await admin.save();

        console.log('Admin account created successfully');

    } catch (error) {
        console.error('Admin Setup Error:', error.message);
        process.exitCode = 1;
    } finally {
        await mongoose.disconnect();
    }
}

createAdmin();
