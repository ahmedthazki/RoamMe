const express = require('express');
const router = express.Router();

const Chat = require('../models/Chat');
const adminAuth = require('../middleware/adminAuth');

// ADMIN: GET ALL CUSTOMER CONVERSATIONS
router.get('/admin/conversations', adminAuth, async (req, res) => {
    try {
        const conversations = await Chat.aggregate([
            {
                $sort: { createdAt: -1 }
            },
            {
                $group: {
                    _id: '$userId',
                    lastMessage: { $first: '$message' },
                    lastMessageAt: { $first: '$createdAt' },
                    lastSender: { $first: '$sender' },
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
                $sort: { lastMessageAt: -1 }
            }
        ]);

        res.status(200).json({
            success: true,
            count: conversations.length,
            data: conversations
        });
    } catch (error) {
        res.status(500).json({
            success: false,
            message: error.message
        });
    }
});

// ADMIN: GET MESSAGES FOR ONE CUSTOMER
router.get('/admin/:userId', adminAuth, async (req, res) => {
    try {
        const messages = await Chat.find({
            userId: req.params.userId
        }).sort({ createdAt: 1 });

        res.status(200).json({
            success: true,
            count: messages.length,
            data: messages
        });
    } catch (error) {
        res.status(400).json({
            success: false,
            message: error.message
        });
    }
});

// ADMIN: MARK CUSTOMER MESSAGES AS READ
router.patch('/admin/:userId/read', adminAuth, async (req, res) => {
    try {
        await Chat.updateMany(
            {
                userId: req.params.userId,
                sender: 'customer',
                isRead: false
            },
            {
                $set: { isRead: true }
            }
        );

        res.status(200).json({
            success: true,
            message: 'Messages marked as read'
        });
    } catch (error) {
        res.status(500).json({
            success: false,
            message: error.message
        });
    }
});

// ADMIN: SEND MESSAGE TO CUSTOMER
router.post('/admin/:userId', adminAuth, async (req, res) => {
    try {
        const { message } = req.body;

        if (!message || !message.trim()) {
            return res.status(400).json({
                success: false,
                message: 'Message is required'
            });
        }

        const newMessage = await Chat.create({
            userId: req.params.userId,
            sender: 'admin',
            message: message.trim()
        });

        res.status(201).json({
            success: true,
            message: 'Message sent successfully',
            data: newMessage
        });
    } catch (error) {
        res.status(400).json({
            success: false,
            message: error.message
        });
    }
});

module.exports = router;