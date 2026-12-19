
const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const Admin = require('../models/Admin');
const Trip = require('../models/Trip');
const Review = require('../models/Review');
const Chat = require('../models/Chat');
const Customer = require('../models/Customer');
const Destination = require('../models/Destination');

const adminAuth = require('../middleware/adminAuth');

// Admin Login
router.post('/login', async (req, res) => {
    try {
        const { email, password } = req.body;

        if (!email || !password) {
            return res.status(400).json({
                success: false,
                message: 'Email and password are required'
            });
        }

        const admin = await Admin.findOne({
            email: email.trim().toLowerCase()
        });

        if (!admin) {
            return res.status(401).json({
                success: false,
                message: 'Invalid email or password'
            });
        }

        const isMatch = await bcrypt.compare(
            password,
            admin.password
        );

        if (!isMatch) {
            return res.status(401).json({
                success: false,
                message: 'Invalid email or password'
            });
        }

        if (!process.env.JWT_SECRET) {
            return res.status(500).json({
                success: false,
                message: 'JWT configuration is missing'
            });
        }

        const token = jwt.sign(
            {
                id: admin._id,
                role: admin.role
            },
            process.env.JWT_SECRET,
            { expiresIn: '1d' }
        );

        res.status(200).json({
            success: true,
            message: 'Admin login successful',
            token,
            admin: {
                id: admin._id,
                name: admin.name,
                email: admin.email,
                role: admin.role
            }
        });

    } catch (error) {
        res.status(500).json({
            success: false,
            message: error.message
        });
    }
});


// Admin Dashboard Statistics
router.get('/dashboard', adminAuth, async (req, res) => {
    try {
        const [
            totalTrips,
            totalReviews,
            totalUsers,
            totalDestinations,
            totalConversations,
            unreadMessages
        ] = await Promise.all([
            Trip.countDocuments(),

            Review.countDocuments(),

            Customer.countDocuments(),

            Destination.countDocuments(),

            Chat.distinct('userId').then(
                userIds => userIds.length
            ),

            Chat.countDocuments({
                sender: 'customer',
                isRead: false
            })
        ]);

        res.status(200).json({
            success: true,
            message: 'Dashboard statistics retrieved successfully',
            data: {
                totalTrips,
                totalReviews,
                totalUsers,
                totalDestinations,
                totalConversations,
                unreadMessages
            }
        });

    } catch (error) {
        res.status(500).json({
            success: false,
            message: 'Unable to retrieve dashboard statistics',
            error: error.message
        });
    }
});


// Admin Profile
router.get('/profile', adminAuth, async (req, res) => {
    try {
        const admin = await Admin.findById(req.admin.id)
            .select('-password');

        if (!admin) {
            return res.status(404).json({
                success: false,
                message: 'Admin not found'
            });
        }

        res.status(200).json({
            success: true,
            data: admin
        });

    } catch (error) {
        res.status(500).json({
            success: false,
            message: error.message
        });
    }
});

module.exports = router;
