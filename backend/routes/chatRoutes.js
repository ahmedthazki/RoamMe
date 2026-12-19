const express = require('express');
const router = express.Router();
const mongoose = require('mongoose');

const Chat = require('../models/Chat');
const adminAuth = require('../middleware/adminAuth');

// ========================================
// USER ID HELPERS
// ========================================

// Supports both ObjectId and legacy String IDs
function getUserIdQuery(userId) {

    const conditions = [
        { userId: userId }
    ];

    if (/^[0-9a-fA-F]{24}$/.test(userId)) {

        conditions.push({
            userId: new mongoose.Types.ObjectId(userId)
        });

    }

    return {
        $or: conditions
    };
}

// Normalize User ID
function normalizeUserId(userId) {

    if (/^[0-9a-fA-F]{24}$/.test(userId)) {

        return new mongoose.Types.ObjectId(userId);

    }

    return userId;
}

// ========================================
// ADMIN: GET ALL CUSTOMER CONVERSATIONS
// ========================================

router.get('/admin/conversations', adminAuth, async (req, res) => {

    try {

        const conversations = await Chat.aggregate([

            {
                $sort: {
                    createdAt: -1
                }
            },

            {
                $group: {

                    _id: '$userId',

                    lastMessage: {
                        $first: '$message'
                    },

                    lastMessageAt: {
                        $first: '$createdAt'
                    },

                    lastSender: {
                        $first: '$sender'
                    },

                    unreadCount: {

                        $sum: {

                            $cond: [

                                {
                                    $and: [
                                        { $eq: ['$sender', 'customer'] },
                                        { $eq: ['$isRead', false] }
                                    ]
                                },

                                1,
                                0

                            ]

                        }

                    }

                }
            },

            {
                $sort: {
                    lastMessageAt: -1
                }
            }

        ]);

        return res.status(200).json({

            success: true,

            count: conversations.length,

            data: conversations

        });

    } catch (error) {

        console.error('Admin Conversations Error:', error);

        return res.status(500).json({

            success: false,

            message: error.message

        });

    }

});

// ========================================
// ADMIN: GET MESSAGES FOR ONE CUSTOMER
// ========================================

router.get('/admin/:userId', adminAuth, async (req, res) => {

    try {

        const { userId } = req.params;

        const messages = await Chat.find(
            getUserIdQuery(userId)
        ).sort({
            createdAt: 1
        });

        return res.status(200).json({

            success: true,

            count: messages.length,

            data: messages

        });

    } catch (error) {

        console.error('Get Messages Error:', error);

        return res.status(500).json({

            success: false,

            message: error.message

        });

    }

});

// ========================================
// ADMIN: MARK CUSTOMER MESSAGES AS READ
// ========================================

router.patch('/admin/:userId/read', adminAuth, async (req, res) => {

    try {

        const { userId } = req.params;

        const result = await Chat.updateMany(

            {
                ...getUserIdQuery(userId),

                sender: 'customer',

                isRead: false
            },

            {
                $set: {
                    isRead: true
                }
            }

        );

        return res.status(200).json({

            success: true,

            message: 'Messages marked as read',

            modifiedCount: result.modifiedCount

        });

    } catch (error) {

        console.error('Mark Messages Read Error:', error);

        return res.status(500).json({

            success: false,

            message: error.message

        });

    }

});

// ========================================
// ADMIN: SEND MESSAGE TO CUSTOMER
// ========================================

router.post('/admin/:userId', adminAuth, async (req, res) => {

    try {

        const { userId } = req.params;

        const { message } = req.body;

        // Validate message
        if (
            !message ||
            typeof message !== 'string' ||
            !message.trim()
        ) {

            return res.status(400).json({

                success: false,

                message: 'Message is required'

            });

        }

        // Save message in MongoDB
        const newMessage = await Chat.create({

            userId: normalizeUserId(userId),

            sender: 'admin',

            message: message.trim(),

            isRead: false,

            isDelivered: false

        });

        console.log(
            'Admin Message Saved:',
            newMessage._id
        );

        // ====================================
        // REAL-TIME SOCKET.IO DELIVERY
        // ====================================

        const io = req.app.get('io');

        if (io) {

            const room = `chat_${userId}`;

            // Send message to Customer Chat Room
            io.to(room).emit(
                'receive_message',
                newMessage.toObject()
            );

            console.log(
                'Admin Reply Sent Through Socket.IO:',
                room
            );

        } else {

            console.error(
                'Socket.IO instance not available'
            );

        }

        // API Response
        return res.status(201).json({

            success: true,

            message: 'Message sent successfully',

            data: newMessage

        });

    } catch (error) {

        console.error('Send Admin Message Error:', error);

        return res.status(500).json({

            success: false,

            message: error.message

        });

    }

});

module.exports = router;